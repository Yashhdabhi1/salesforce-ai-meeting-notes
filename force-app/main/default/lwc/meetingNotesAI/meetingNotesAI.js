import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import analyzeNotes from '@salesforce/apex/MeetingNotesController.analyzeNotes';
import createTask from '@salesforce/apex/MeetingNotesController.createTask';
import createContact from '@salesforce/apex/MeetingNotesController.createContact';
import createOpportunity from '@salesforce/apex/MeetingNotesController.createOpportunity';

export default class MeetingNotesAI extends LightningElement {
    @api recordId; // Optional: context record ID if placed on a Record Page (e.g. Account page)
    
    notesText = '';
    isAnalyzing = false;
    isCreating = false;
    showPreview = false;
    
    errorMessage = '';
    successMessage = '';
    
    @track previewData = {};

    priorityOptions = [
        { label: 'High', value: 'High' },
        { label: 'Normal', value: 'Normal' },
        { label: 'Low', value: 'Low' }
    ];

    stageOptions = [
        { label: 'Prospecting', value: 'Prospecting' },
        { label: 'Qualification', value: 'Qualification' },
        { label: 'Needs Analysis', value: 'Needs Analysis' },
        { label: 'Value Proposition', value: 'Value Proposition' },
        { label: 'Proposal/Price Quote', value: 'Proposal/Price Quote' },
        { label: 'Closed Won', value: 'Closed Won' }
    ];

    handleNotesChange(event) {
        this.notesText = event.target.value;
        this.errorMessage = '';
        this.successMessage = '';
    }

    async handleAnalyzeNotes() {
        if (!this.notesText || !this.notesText.trim()) {
            this.showToast('Validation Error', 'Please enter meeting notes before analyzing.', 'warning');
            return;
        }

        this.isAnalyzing = true;
        this.errorMessage = '';
        this.successMessage = '';
        this.showPreview = false;

        try {
            const result = await analyzeNotes({ notes: this.notesText });
            
            if (result.success) {
                this.previewData = result.data ? JSON.parse(JSON.stringify(result.data)) : {};
                this.showPreview = true;
                this.showToast('AI Analysis Complete', 'Review the extracted record details below.', 'success');
            } else {
                this.errorMessage = result.message;
                this.showToast('Analysis Failed', result.message, 'error');
            }
        } catch (error) {
            this.errorMessage = error.body ? error.body.message : 'Unexpected error during analysis.';
            this.showToast('Error', this.errorMessage, 'error');
        } finally {
            this.isAnalyzing = false;
        }
    }

    handleFieldChange(event) {
        const field = event.target.dataset.field;
        const objectType = event.target.dataset.object;
        const value = event.target.value;

        if (this.previewData[objectType]) {
            this.previewData[objectType][field] = value;
        }
    }

    async handleCreateRecords() {
        this.isCreating = true;
        this.errorMessage = '';
        this.successMessage = '';
        
        let createdCount = 0;
        let createdDetails = [];

        try {
            // 1. Create Contact if present
            let createdContactId = null;
            if (this.previewData.contact && this.previewData.contact.lastName) {
                createdContactId = await createContact({
                    firstName: this.previewData.contact.firstName,
                    lastName: this.previewData.contact.lastName,
                    email: this.previewData.contact.email,
                    phone: this.previewData.contact.phone
                });
                createdCount++;
                createdDetails.push(`Contact ID: ${createdContactId}`);
            }

            // 2. Create Opportunity if present
            if (this.previewData.opportunity && this.previewData.opportunity.name) {
                const oppId = await createOpportunity({
                    name: this.previewData.opportunity.name,
                    stageName: this.previewData.opportunity.stageName,
                    amount: this.previewData.opportunity.amount,
                    closeDate: this.previewData.opportunity.closeDate,
                    probability: this.previewData.opportunity.probability
                });
                createdCount++;
                createdDetails.push(`Opportunity ID: ${oppId}`);
            }

            // 3. Create Task if present (Link to recordId if available)
            if (this.previewData.task && this.previewData.task.subject) {
                const taskId = await createTask({
                    subject: this.previewData.task.subject,
                    description: this.previewData.task.description,
                    dueDate: this.previewData.task.dueDate,
                    priority: this.previewData.task.priority,
                    relatedRecordId: this.recordId || null
                });
                createdCount++;
                createdDetails.push(`Task ID: ${taskId}`);
            }

            if (createdCount > 0) {
                this.successMessage = `Successfully created ${createdCount} record(s): ${createdDetails.join(', ')}`;
                this.showToast('Success!', `Created ${createdCount} Salesforce record(s).`, 'success');
                this.showPreview = false;
                this.notesText = '';
                this.previewData = {};
            } else {
                this.showToast('No Records Created', 'No valid Task, Contact, or Opportunity data was found to create.', 'info');
            }

        } catch (error) {
            this.errorMessage = error.body ? error.body.message : 'Error creating records.';
            this.showToast('DML Error', this.errorMessage, 'error');
        } finally {
            this.isCreating = false;
        }
    }

    handleCancelPreview() {
        this.showPreview = false;
        this.previewData = {};
        this.showToast('Cancelled', 'Preview discarded.', 'info');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }
}