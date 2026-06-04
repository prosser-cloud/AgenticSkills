@isTest
private class CaseInteractionRetrieverTest {

    private static Case createCase() {
        Case c = new Case(Subject = 'Test Case', Status = 'New', Origin = 'Phone');
        insert c;
        return c;
    }

    // ───── JSON structure ─────

    @isTest
    static void testJsonHasAllTopLevelKeys() {
        Case c = createCase();

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        List<CaseInteractionRetriever.Result> results = CaseInteractionRetriever.retrieveInteractions(
            new List<CaseInteractionRetriever.Request>{ req }
        );

        Assert.areEqual(1, results.size());
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(results[0].jsonOutput);
        Assert.isTrue(parsed.containsKey('CaseFeed'),          'JSON must contain CaseFeed');
        Assert.isTrue(parsed.containsKey('VoiceCalls'),        'JSON must contain VoiceCalls');
        Assert.isTrue(parsed.containsKey('MessagingSessions'), 'JSON must contain MessagingSessions');
        Assert.isTrue(parsed.containsKey('EmailMessages'),     'JSON must contain EmailMessages');
    }

    @isTest
    static void testOutputIsValidJson() {
        Case c = createCase();

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        String output = CaseInteractionRetriever.retrieveInteractions(
            new List<CaseInteractionRetriever.Request>{ req }
        )[0].jsonOutput;

        Assert.isNotNull(output);
        Object parsed = JSON.deserializeUntyped(output);
        Assert.isNotNull(parsed);
    }

    // ───── Arrays always present ─────

    @isTest
    static void testAllArraysReturnedEvenWhenEmpty() {
        Case c = createCase();

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        Assert.isNotNull(parsed.get('CaseFeed'));
        Assert.isNotNull(parsed.get('VoiceCalls'));
        Assert.isNotNull(parsed.get('MessagingSessions'));
        Assert.isNotNull(parsed.get('EmailMessages'));
    }

    // ───── CaseFeed ─────

    @isTest
    static void testCaseFeedItemIncluded() {
        Case c = createCase();
        insert new FeedItem(ParentId = c.Id, Body = 'Test chatter post');

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        List<Object> feeds = (List<Object>) parsed.get('CaseFeed');
        Assert.areEqual(1, feeds.size());
        Map<String, Object> entry = (Map<String, Object>) feeds[0];
        Assert.areEqual('Test chatter post', entry.get('Body'));
        Assert.isTrue(entry.containsKey('CreatedByName'));
        Assert.isTrue(entry.containsKey('CreatedDate'));
        Assert.isTrue(entry.containsKey('Visibility'));
    }

    @isTest
    static void testCaseFeedCreatorNameResolvedFromUser() {
        Case c = createCase();
        insert new FeedItem(ParentId = c.Id, Body = 'Posted by running user');

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        List<Object> feeds = (List<Object>) parsed.get('CaseFeed');
        String creatorName = (String) ((Map<String, Object>) feeds[0]).get('CreatedByName');
        Assert.areNotEqual('Unknown', creatorName, 'Creator name should be resolved from User map');
    }

    // ───── EmailMessage content priority ─────

    @isTest
    static void testEmailSdoSummaryTakesPriority() {
        Case c = createCase();
        insert new EmailMessage(
            ParentId = c.Id,
            Subject = 'Test',
            FromAddress = 'a@test.com',
            ToAddress = 'b@test.com',
            TextBody = 'Plain text',
            SDO_Service_Email_Summary__c = 'SDO summary',
            Incoming = true
        );

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        List<Object> emails = (List<Object>) parsed.get('EmailMessages');
        Assert.areEqual('SDO summary', ((Map<String, Object>) emails[0]).get('Content'));
    }

    @isTest
    static void testEmailFallsBackToTextBody() {
        Case c = createCase();
        insert new EmailMessage(
            ParentId = c.Id,
            Subject = 'Test',
            FromAddress = 'a@test.com',
            ToAddress = 'b@test.com',
            TextBody = 'Plain text body',
            Incoming = true
        );

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        List<Object> emails = (List<Object>) parsed.get('EmailMessages');
        Assert.areEqual('Plain text body', ((Map<String, Object>) emails[0]).get('Content'));
    }

    @isTest
    static void testEmailFallsBackToHtmlBody() {
        Case c = createCase();
        insert new EmailMessage(
            ParentId = c.Id,
            Subject = 'Test',
            FromAddress = 'a@test.com',
            ToAddress = 'b@test.com',
            HtmlBody = '<p>HTML body</p>',
            Incoming = true
        );

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        List<Object> emails = (List<Object>) parsed.get('EmailMessages');
        String content = (String) ((Map<String, Object>) emails[0]).get('Content');
        // The org may strip HTML tags, so assert the text content is present
        Assert.isTrue(content.contains('HTML body'), 'Content should include HtmlBody text');
    }

    // ───── EmailMessage field mapping ─────

    @isTest
    static void testEmailFieldsMappedCorrectly() {
        Case c = createCase();
        insert new EmailMessage(
            ParentId = c.Id,
            Subject = 'Subject Line',
            FromName = 'John Doe',
            FromAddress = 'john@example.com',
            ToAddress = 'jane@example.com',
            CcAddress = 'cc@example.com',
            TextBody = 'Hello',
            Incoming = true
        );

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        Map<String, Object> entry = (Map<String, Object>) ((List<Object>) parsed.get('EmailMessages'))[0];
        Assert.areEqual('Subject Line',      entry.get('Subject'));
        Assert.areEqual('John Doe',          entry.get('FromName'));
        Assert.areEqual('john@example.com',  entry.get('FromAddress'));
        Assert.areEqual('jane@example.com',  entry.get('ToAddress'));
        Assert.areEqual('cc@example.com',    entry.get('CcAddress'));
    }

    @isTest
    static void testMultipleEmailMessages() {
        Case c = createCase();
        insert new List<EmailMessage>{
            new EmailMessage(ParentId = c.Id, Subject = 'Email 1', FromAddress = 'a@test.com', ToAddress = 'b@test.com', TextBody = 'Body 1', Incoming = true),
            new EmailMessage(ParentId = c.Id, Subject = 'Email 2', FromAddress = 'a@test.com', ToAddress = 'b@test.com', TextBody = 'Body 2', Incoming = false)
        };

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = '';

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
            CaseInteractionRetriever.retrieveInteractions(new List<CaseInteractionRetriever.Request>{ req })[0].jsonOutput
        );

        Assert.areEqual(2, ((List<Object>) parsed.get('EmailMessages')).size());
    }

    // ───── Bulkification ─────

    @isTest
    static void testBulkification() {
        List<Case> cases = new List<Case>{
            new Case(Subject = 'Case 1', Status = 'New', Origin = 'Phone'),
            new Case(Subject = 'Case 2', Status = 'New', Origin = 'Phone'),
            new Case(Subject = 'Case 3', Status = 'New', Origin = 'Phone')
        };
        insert cases;

        List<CaseInteractionRetriever.Request> reqs = new List<CaseInteractionRetriever.Request>();
        for (Case c : cases) {
            CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
            req.caseId = c.Id;
            req.transcriptFlowName = '';
            reqs.add(req);
        }

        List<CaseInteractionRetriever.Result> results = CaseInteractionRetriever.retrieveInteractions(reqs);
        Assert.areEqual(3, results.size());
        for (CaseInteractionRetriever.Result res : results) {
            Assert.isNotNull(res.jsonOutput);
        }
    }

    // ───── Transcript flow not found ─────

    @isTest
    static void testInvalidTranscriptFlowNameHandledGracefully() {
        Case c = createCase();

        CaseInteractionRetriever.Request req = new CaseInteractionRetriever.Request();
        req.caseId = c.Id;
        req.transcriptFlowName = 'Nonexistent_Flow_XYZ';

        List<CaseInteractionRetriever.Result> results = CaseInteractionRetriever.retrieveInteractions(
            new List<CaseInteractionRetriever.Request>{ req }
        );

        Assert.areEqual(1, results.size());
        Assert.isNotNull(results[0].jsonOutput);
    }
}
