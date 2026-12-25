# Salesforce AI Meeting Notes Analyzer 🚀

An enterprise-grade, full-stack Salesforce integration that converts raw, unstructured meeting notes into structured CRM records (Tasks, Contacts, Opportunities) using Apex, Lightning Web Components (LWC), and Google Gemini AI.

![Salesforce](https://img.shields.io/badge/Salesforce-Lightning-blue)
![Apex](https://img.shields.io/badge/Apex-Async%20%26%20REST-orange)
![LWC](https://img.shields.io/badge/LWC-Human--in--the--Loop-green)
![Security](https://img.shields.io/badge/Security-Named%20Credentials-red)

---

## 🔑 Key Features & Architecture

* **Human-in-the-Loop Verification UI:** Built a 3-state LWC (Input → Preview → Creation Log) allowing users to review and edit AI-extracted fields before executing DML operations, preventing hallucination errors in CRM data.
* **Type-Safe DTO Deserialization:** Used Apex Data Transfer Objects (DTOs) with `JSON.deserialize()` to parse structured LLM responses into strongly typed Apex objects instead of untyped maps.
* **Secure Enterprise Architecture:** Configured Named Credentials and Custom Settings to keep API endpoints and authentication tokens out of source code.
* **Robust Error & Duplicate Handling:** Implemented custom exception handling, markdown fence stripping for LLM output, and DML duplicate checking for Contact emails.
* **Comprehensive Test Coverage:** Achieved 90%+ code coverage using `HttpCalloutMock` for success, bad request, and malformed JSON scenarios.

---

## 🛠️ Tech Stack & Concepts

* **Frontend:** Lightning Web Components (LWC), SLDS styling, Toast Notifications, Tracked Properties.
* **Backend:** Apex (`with sharing`), Custom Exception Handling, DTO Architecture, REST API Callouts.
* **Security & Config:** Named Credentials, List Custom Settings, FLS/Sharing Awareness.
* **AI Provider:** Google Gemini REST API (`gemini-3.5-flash-lite`).
* **Testing:** Apex Unit Tests, `HttpCalloutMock`, `@TestSetup`.

---

## 📁 Repository Structure

```
force-app/
 └── main/
      └── default/
           ├── classes/
           │    ├── MeetingNoteDTO.cls
           │    ├── MeetingNotesAIService.cls
           │    ├── MeetingNotesAIServiceTest.cls
           │    ├── MeetingNotesController.cls
           │    └── MeetingNotesControllerTest.cls
           └── lwc/
                └── meetingNotesAI/
                     ├── meetingNotesAI.html
                     ├── meetingNotesAI.js
                     ├── meetingNotesAI.css
                     └── meetingNotesAI.js-meta.xml
```

---

## ⚙️ Setup & Installation

1. Deploy the `force-app` metadata to your Salesforce org via Salesforce CLI:
   ```bash
   sf project deploy start --target-org YourOrgAlias
   ```
2. Enable List Custom Settings in Setup (**Schema Settings -> Manage List Custom Settings Type = Enabled**).
3. Create a Custom Setting record `MeetingNotes_Config__c` named `Default` with your Gemini API key.
4. Create a Named Credential `Gemini_AI` targeting `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent` with **No Authentication**.
5. Add the `AI Meeting Notes Analyzer` component to any Account or Home Page via Lightning App Builder.