public without sharing class MeetingNotesAIService {
    private static final String NAMED_CREDENTIAL_NAME = 'Gemini_AI';
    
    // Strict prompt forcing Gemini to return structured JSON matching our DTO
    private static final String SYSTEM_PROMPT = 
        'You are a Salesforce CRM assistant. Analyze the following meeting notes and extract structured record information. ' +
        'Respond ONLY with a raw, valid JSON object containing NO markdown formatting, NO backticks, and NO conversational text. ' +
        'The JSON structure MUST follow this exact schema:\n' +
        '{\n' +
        '  "actionType": "create_records",\n' +
        '  "task": {\n' +
        '    "subject": "Follow-up task subject",\n' +
        '    "description": "Detailed summary of action items",\n' +
        '    "dueDate": "YYYY-MM-DD",\n' +
        '    "priority": "High" or "Normal" or "Low"\n' +
        '  },\n' +
        '  "opportunity": {\n' +
        '    "name": "Opportunity Name",\n' +
        '    "stageName": "Prospecting" or "Qualification" or "Closed Won",\n' +
        '    "amount": 10000,\n' +
        '    "closeDate": "YYYY-MM-DD",\n' +
        '    "probability": 50\n' +
        '  },\n' +
        '  "contact": {\n' +
        '    "firstName": "John",\n' +
        '    "lastName": "Doe",\n' +
        '    "email": "john.doe@example.com",\n' +
        '    "phone": "555-123-4567",\n' +
        '    "company": "Company Name"\n' +
        '  }\n' +
        '}\n' +
        'If any section (like opportunity or contact) is not mentioned in the notes, omit that object key or set it to null.\n\n' +
        'Meeting Notes:\n';

    /**
     * Main entry point: Analyzes meeting notes via Gemini API and returns a parsed DTO
     */
    public static MeetingNoteDTO analyzeNotes(String notes) {
        if (String.isBlank(notes)) {
            throw new MeetingNotesException('Meeting notes cannot be empty.');
        }

        String apiKey = getApiKey();
        if (String.isBlank(apiKey)) {
            throw new MeetingNotesException('API Key is missing in Custom Settings (MeetingNotes_Config__c).');
        }

        // Construct complete prompt
        String fullPrompt = SYSTEM_PROMPT + notes;
        
        // Build & execute HTTP Request
        HttpRequest req = buildHttpRequest(fullPrompt, apiKey);
        Http http = new Http();
        HttpResponse res;
        
        try {
            res = http.send(req);
        } catch (Exception e) {
            throw new MeetingNotesException('HTTP Callout failed: ' + e.getMessage());
        }

        if (res.getStatusCode() != 200) {
            throw new MeetingNotesException('Gemini API returned status code ' + res.getStatusCode() + ': ' + res.getBody());
        }

        // Parse and return the DTO
        return parseGeminiResponse(res.getBody());
    }

    /**
     * Constructs the HTTP Request using the Named Credential and Custom Setting API Key
     */
    private static HttpRequest buildHttpRequest(String promptText, String apiKey) {
        HttpRequest req = new HttpRequest();
        // Uses Named Credential endpoint + URL parameter for free-tier Gemini API key
        req.setEndpoint('callout:' + NAMED_CREDENTIAL_NAME + '?key=' + EncodingUtil.urlEncode(apiKey, 'UTF-8'));
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(60000); // 60 second timeout for AI generation

        // Gemini REST API JSON payload body structure
        Map<String, Object> textPart = new Map<String, Object>{ 'text' => promptText };
        Map<String, Object> partsContainer = new Map<String, Object>{ 'parts' => new List<Object>{ textPart } };
        Map<String, Object> payload = new Map<String, Object>{ 'contents' => new List<Object>{ partsContainer } };

        req.setBody(JSON.serialize(payload));
        return req;
    }

    /**
     * Extracts text from Gemini REST response payload and deserializes into DTO
     */
    private static MeetingNoteDTO parseGeminiResponse(String responseBody) {
        try {
            Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            List<Object> candidates = (List<Object>) root.get('candidates');
            if (candidates == null || candidates.isEmpty()) {
                throw new MeetingNotesException('No response candidates returned from Gemini API.');
            }

            Map<String, Object> firstCandidate = (Map<String, Object>) candidates[0];
            Map<String, Object> content = (Map<String, Object>) firstCandidate.get('content');
            List<Object> parts = (List<Object>) content.get('parts');
            Map<String, Object> firstPart = (Map<String, Object>) parts[0];
            
            String rawText = (String) firstPart.get('text');
            
            // Clean markdown fences (e.g. ```json ... ```) if Gemini includes them
            String cleanedJson = sanitizeJsonText(rawText);

            // Deserialize clean JSON into our typed DTO
            return (MeetingNoteDTO) JSON.deserialize(cleanedJson, MeetingNoteDTO.class);
            
        } catch (JSONException je) {
            throw new MeetingNotesException('Failed to parse AI response into JSON. Raw response: ' + responseBody + ' | Error: ' + je.getMessage());
        } catch (Exception e) {
            throw new MeetingNotesException('Error processing Gemini response: ' + e.getMessage());
        }
    }

    /**
     * Helper to strip markdown code blocks (```json ... ```) that LLMs sometimes add
     */
    private static String sanitizeJsonText(String rawText) {
        if (String.isBlank(rawText)) return '{}';
        String cleaned = rawText.trim();
        
        // Strip leading ```json or ```
        if (cleaned.startsWith('```json')) {
            cleaned = cleaned.substring(7);
        } else if (cleaned.startsWith('```')) {
            cleaned = cleaned.substring(3);
        }
        
        // Strip trailing ```
        if (cleaned.endsWith('```')) {
            cleaned = cleaned.substring(0, cleaned.length() - 3);
        }
        
        return cleaned.trim();
    }

    /**
     * Fetches API Key from Custom Setting 'Default' record
     */
    private static String getApiKey() {
        MeetingNotes_Config__c config = MeetingNotes_Config__c.getInstance('Default');
        return config != null ? config.Api_Key__c : null;
    }

    public class MeetingNotesException extends Exception {}
}