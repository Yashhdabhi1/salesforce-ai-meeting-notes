@IsTest
private class MeetingNotesControllerTest {

    @IsTest
    static void testAnalyzeNotesControllerSuccess() {
        // Insert custom setting
        insert new MeetingNotes_Config__c(Name = 'Default', Api_Key__c = 'test_key');
        
        Test.setMock(HttpCalloutMock.class, new ControllerHttpMockSuccess());

        Test.startTest();
        MeetingNotesController.MeetingNoteResponseWrapper response = 
            MeetingNotesController.analyzeNotes('Client meeting notes...');
        Test.stopTest();

        System.assertEquals(true, response.success, 'Response should be successful');
        System.assertNotEquals(null, response.data, 'Data DTO should be populated');
    }

    @IsTest
    static void testAnalyzeNotesControllerBlank() {
        Test.startTest();
        MeetingNotesController.MeetingNoteResponseWrapper response = 
            MeetingNotesController.analyzeNotes('');
        Test.stopTest();

        System.assertEquals(false, response.success, 'Should fail on blank notes');
    }

    @IsTest
    static void testCreateTaskRecord() {
        Test.startTest();
        Id taskId = MeetingNotesController.createTask(
            'Call client', 
            'Review proposal', 
            Date.today().addDays(3), 
            'High', 
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, taskId, 'Task ID should be returned');
        Task t = [SELECT Subject, Priority FROM Task WHERE Id = :taskId];
        System.assertEquals('Call client', t.Subject);
    }

    @IsTest
    static void testCreateContactRecord() {
        Test.startTest();
        Id contactId = MeetingNotesController.createContact(
            'Alice', 
            'Smith', 
            'alice.smith@test.com', 
            '555-0192'
        );
        Test.stopTest();

        System.assertNotEquals(null, contactId, 'Contact ID should be returned');
        Contact c = [SELECT FirstName, LastName, Email FROM Contact WHERE Id = :contactId];
        System.assertEquals('Alice', c.FirstName);
    }

    @IsTest
    static void testCreateOpportunityRecord() {
        Test.startTest();
        Id oppId = MeetingNotesController.createOpportunity(
            'Enterprise Deal', 
            'Qualification', 
            50000.00, 
            Date.today().addDays(60), 
            30
        );
        Test.stopTest();

        System.assertNotEquals(null, oppId, 'Opportunity ID should be returned');
        Opportunity opp = [SELECT Name, Amount FROM Opportunity WHERE Id = :oppId];
        System.assertEquals('Enterprise Deal', opp.Name);
        System.assertEquals(50000.00, opp.Amount);
    }

    // --- MOCK FOR CONTROLLER ---
    private class ControllerHttpMockSuccess implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            res.setBody('{"candidates": [{"content": {"parts": [{"text": "{\\"actionType\\":\\"create_records\\"}"}]}}]}');
            return res;
        }
    }
}