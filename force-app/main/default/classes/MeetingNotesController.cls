public with sharing class MeetingNotesController {
    /**
     * Called from LWC to send raw meeting notes to Gemini and return the structured DTO preview
     */
    @AuraEnabled(cacheable=false)
    public static MeetingNoteResponseWrapper analyzeNotes(String notes) {
        try {
            if (String.isBlank(notes)) {
                return new MeetingNoteResponseWrapper(false, 'Please enter meeting notes before analyzing.', null);
            }
            
            // Invoke service layer to make callout and parse response
            MeetingNoteDTO parsedData = MeetingNotesAIService.analyzeNotes(notes);
            return new MeetingNoteResponseWrapper(true, 'Notes analyzed successfully. Review the extracted data below.', parsedData);
            
        } catch (Exception e) {
            // Return clean error wrapper to UI instead of unhandled exception stack trace
            return new MeetingNoteResponseWrapper(false, 'Error: ' + e.getMessage(), null);
        }
    }

    /**
     * Creates a Task record based on user confirmation/edits
     */
    @AuraEnabled
    public static Id createTask(String subject, String description, Date dueDate, String priority, Id relatedRecordId) {
        try {
            Task t = new Task(
                Subject = String.isNotBlank(subject) ? subject : 'Follow-up from Meeting',
                Description = description,
                ActivityDate = dueDate != null ? dueDate : Date.today().addDays(7),
                Priority = String.isNotBlank(priority) ? priority : 'Normal',
                Status = 'Not Started',
                WhatId = relatedRecordId
            );
            insert t;
            return t.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Failed to create Task: ' + e.getMessage());
        }
    }

    /**
     * Creates a Contact record (handles potential duplicate emails gracefully)
     */
    @AuraEnabled
    public static Id createContact(String firstName, String lastName, String email, String phone) {
        try {
            if (String.isBlank(lastName)) {
                throw new AuraHandledException('Contact Last Name is required.');
            }

            Contact c = new Contact(
                FirstName = firstName,
                LastName = lastName,
                Email = email,
                Phone = phone
            );
            insert c;
            return c.Id;
        } catch (DmlException de) {
            // Check if failure is due to duplicate email
            if (de.getNumDml() > 0 && de.getDmlType(0) == StatusCode.DUPLICATE_VALUE && String.isNotBlank(email)) {
                List<Contact> existing = [SELECT Id FROM Contact WHERE Email = :email LIMIT 1];
                if (!existing.isEmpty()) {
                    return existing[0].Id; // Return existing contact ID if duplicate found
                }
            }
            throw new AuraHandledException('Failed to create Contact: ' + de.getMessage());
        } catch (Exception e) {
            throw new AuraHandledException('Failed to create Contact: ' + e.getMessage());
        }
    }

    /**
     * Creates an Opportunity record linked optionally to a Contact
     */
    @AuraEnabled
    public static Id createOpportunity(String name, String stageName, Decimal amount, Date closeDate, Decimal probability) {
        try {
            if (String.isBlank(name)) {
                throw new AuraHandledException('Opportunity Name is required.');
            }

            Opportunity opp = new Opportunity(
                Name = name,
                StageName = String.isNotBlank(stageName) ? stageName : 'Prospecting',
                Amount = amount != null ? amount : 0.00,
                CloseDate = closeDate != null ? closeDate : Date.today().addDays(30),
                Probability = probability != null ? probability : 10
            );
            insert opp;
            return opp.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Failed to create Opportunity: ' + e.getMessage());
        }
    }

    /**
     * Wrapper class for standardizing LWC AJAX responses
     */
    public class MeetingNoteResponseWrapper {
        @AuraEnabled public Boolean success { get; private set; }
        @AuraEnabled public String message { get; private set; }
        @AuraEnabled public MeetingNoteDTO data { get; private set; }
        
        public MeetingNoteResponseWrapper(Boolean success, String message, MeetingNoteDTO data) {
            this.success = success;
            this.message = message;
            this.data = data;
        }
    }
}