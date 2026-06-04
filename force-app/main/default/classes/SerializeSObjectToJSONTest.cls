@isTest
private class SerializeSObjectToJSONTest {

    @isTest
    static void testSingleSObject() {
        Skill skill = [SELECT Id, MasterLabel FROM Skill LIMIT 1];

        SerializeSObjectToJSON.Requests req = new SerializeSObjectToJSON.Requests();
        req.inputSObject = skill;

        List<SerializeSObjectToJSON.Results> results = SerializeSObjectToJSON.serialize(
            new List<SerializeSObjectToJSON.Requests>{ req }
        );

        Assert.areEqual(1, results.size());
        String json = results[0].serializedSObjectString;
        Assert.isTrue(json.startsWith('['), 'Output should be a JSON array');
        Assert.isTrue(json.contains(skill.Id), 'Output should contain the record Id');
    }

    @isTest
    static void testSObjectList() {
        List<Skill> skills = [SELECT Id, MasterLabel FROM Skill LIMIT 3];
        Assert.isTrue(skills.size() > 0, 'Org must have at least one Skill for this test');

        SerializeSObjectToJSON.Requests req = new SerializeSObjectToJSON.Requests();
        req.inputSObjectList = new List<SObject>();
        req.inputSObjectList.addAll(skills);

        List<SerializeSObjectToJSON.Results> results = SerializeSObjectToJSON.serialize(
            new List<SerializeSObjectToJSON.Requests>{ req }
        );

        Assert.areEqual(1, results.size());
        String json = results[0].serializedSObjectString;
        Assert.isTrue(json.startsWith('['), 'Output should be a JSON array');
        for (Skill s : skills) {
            Assert.isTrue(json.contains(s.Id), 'Output should contain Id: ' + s.Id);
        }
    }

    @isTest
    static void testSingleAndListCombined() {
        List<Skill> skills = [SELECT Id FROM Skill LIMIT 2];
        Assert.isTrue(skills.size() >= 2, 'Org must have at least two Skills for this test');

        SerializeSObjectToJSON.Requests req = new SerializeSObjectToJSON.Requests();
        req.inputSObjectList = new List<SObject>{ skills[0] };
        req.inputSObject = skills[1];

        List<SerializeSObjectToJSON.Results> results = SerializeSObjectToJSON.serialize(
            new List<SerializeSObjectToJSON.Requests>{ req }
        );

        String json = results[0].serializedSObjectString;
        Assert.isTrue(json.contains(skills[0].Id), 'Array item should be present');
        Assert.isTrue(json.contains(skills[1].Id), 'Appended singleton should be present');
        // Both records in one array — count opening braces as a proxy
        Integer count = json.split('\\{').size() - 1;
        Assert.isTrue(count >= 2, 'Combined output should contain at least two objects');
    }

    @isTest
    static void testBulkification() {
        List<Skill> skills = [SELECT Id FROM Skill LIMIT 1];
        Assert.isTrue(skills.size() > 0, 'Org must have at least one Skill for this test');

        List<SerializeSObjectToJSON.Requests> reqs = new List<SerializeSObjectToJSON.Requests>();
        for (Integer i = 0; i < 5; i++) {
            SerializeSObjectToJSON.Requests req = new SerializeSObjectToJSON.Requests();
            req.inputSObject = skills[0];
            reqs.add(req);
        }

        List<SerializeSObjectToJSON.Results> results = SerializeSObjectToJSON.serialize(reqs);
        Assert.areEqual(5, results.size(), 'Should return one result per input request');
    }

    @isTest
    static void testNullInputs() {
        SerializeSObjectToJSON.Requests req = new SerializeSObjectToJSON.Requests();

        List<SerializeSObjectToJSON.Results> results = SerializeSObjectToJSON.serialize(
            new List<SerializeSObjectToJSON.Requests>{ req }
        );

        Assert.areEqual(1, results.size());
        Assert.isNull(results[0].serializedSObjectString, 'Null inputs should produce a null output string');
    }
}
