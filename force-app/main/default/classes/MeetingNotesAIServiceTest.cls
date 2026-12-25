@IsTest
private class MeetingNotesAIServiceTest {

    @TestSetup
    static void setupTestData() {
        // Insert custom setting record required by the service
        MeetingNotes_Config__c config = new MeetingNotes_Config__c(
            Name = 'Default',
            Api_Key__c = 'AIzaSyTestApiKey123456789'
        );
        insert config;
    }

    @IsTest
    static void testAnalyzeNotesSuccess() {
        // Set up the HTTP callout mock
        Test.setMock(HttpCalloutMock.class, new GeminiHttpCalloutMockSuccess());

        Test.startTest();
        MeetingNoteDTO result = MeetingNotesAIService.analyzeNotes('Met with Jane Doe about a $20,000 project.');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result DTO should not be null');
        System.assertEquals('create_records', result.actionType, 'Action type should match');
        System.assertNotEquals(null, result.task, 'Task data should be parsed');
        System.assertEquals('Follow-up with Jane', result.task.subject, 'Task subject should match mock');
    }

    @IsTest
    static void testAnalyzeNotesEmptyInput() {
        Boolean exceptionCaught = false;
        Test.startTest();
        try {
            MeetingNotesAIService.analyzeNotes('');
        } catch (MeetingNotesAIService.MeetingNotesException e) {
            exceptionCaught = true;
            System.assert(e.getMessage().contains('cannot be empty'), 'Expected empty notes exception');
        }
        Test.stopTest();

        System.assert(exceptionCaught, 'Exception should have been thrown for blank notes');
    }

    @IsTest
    static void testAnalyzeNotesApiError() {
        // Mock a 400 Bad Request response from Gemini
        Test.setMock(HttpCalloutMock.class, new GeminiHttpCalloutMockError());

        Boolean exceptionCaught = false;
        Test.startTest();
        try {
            MeetingNotesAIService.analyzeNotes('Test notes');
        } catch (MeetingNotesAIService.MeetingNotesException e) {
            exceptionCaught = true;
            System.assert(e.getMessage().contains('Gemini API returned status code 400'), 'Expected API error status');
        }
        Test.stopTest();

        System.assert(exceptionCaught, 'Exception should have been thrown for non-200 status');
    }

    // --- MOCK CLASSES ---

    private class GeminiHttpCalloutMockSuccess implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            // Simulating Gemini's nested response structure containing our JSON string
            String mockJsonResponse = '{\n' +
                '  "candidates": [\n' +
                '    {\n' +
                '      "content": {\n' +
                '        "parts": [\n' +
                '          {\n' +
                '            "text": "```json\\n{\\n  \\"actionType\\": \\"create_records\\",\\n  \\"task\\": {\\n    \\"subject\\": \\"Follow-up with Jane\\",\\n    \\"description\\": \\"Discuss project scope\\",\\n    \\"dueDate\\": \\"2026-12-30\\",\\n    \\"priority\\": \\"High\\"\\n  },\\n  \\"contact\\": {\\n    \\"firstName\\": \\"Jane\\",\\n    \\"lastName\\": \\"Doe\\",\\n    \\"email\\": \\"jane.doe@test.com\\",\\n    \\"phone\\": \\"555-9876\\",\\n    \\"company\\": \\"Test Corp\\"\\n  },\\n  \\"opportunity\\": {\\n    \\"name\\": \\"Test Project Deal\\",\\n    \\"stageName\\": \\"Prospecting\\",\\n    \\"amount\\": 20000,\\n    \\"closeDate\\": \\"2027-01-30\\",\\n    \\"probability\\": 50\\n  }\\n}\\n```"\n' +
                '          }\n' +
                '        ]\n' +
                '      }\n' +
                '    }\n' +
                '  ]\n' +
                '}';
            
            res.setBody(mockJsonResponse);
            return res;
        }
    }

    private class GeminiHttpCalloutMockError implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(400);
            res.setBody('{"error": {"message": "API key not valid."}}');
            return res;
        }
    }
}