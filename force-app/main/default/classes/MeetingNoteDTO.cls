public class MeetingNoteDTO {
    @AuraEnabled public String actionType;
    @AuraEnabled public TaskDTO task;
    @AuraEnabled public OpportunityDTO opportunity;
    @AuraEnabled public ContactDTO contact;
    @AuraEnabled public LeadDTO lead;

    public class TaskDTO{
        @AuraEnabled public String subject;
        @AuraEnabled public String description;
        @AuraEnabled public Date dueDate;
        @AuraEnabled public String Priority;
    }

    public class OpportunityDTO{
        @AuraEnabled public String name;
        @AuraEnabled public String stageName;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public Date closeDate;
        @AuraEnabled public Decimal probability;
    }

    public class ContactDTO {
        @AuraEnabled public String firstName;
        @AuraEnabled public String lastName;
        @AuraEnabled public String email;
        @AuraEnabled public String phone;
        @AuraEnabled public String company;
    }

    public class LeadDTO {
        @AuraEnabled public String firstName;
        @AuraEnabled public String lastName;
        @AuraEnabled public String company;
        @AuraEnabled public String email;
    }
}