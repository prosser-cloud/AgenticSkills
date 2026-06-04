@isTest
private class SkillRequirementProcessorTest {

    private static final String SKILL_ID   = '0pixx0000000001';
    private static final String SKILL_ID_2 = '0pixx0000000002';

    private static String buildJson(String complexity, List<Map<String, Object>> skills) {
        List<String> skillEntries = new List<String>();
        for (Map<String, Object> s : skills) {
            skillEntries.add(JSON.serialize(s));
        }
        return '{"Complexity":"' + complexity + '","Skills":[' + String.join(skillEntries, ',') + ']}';
    }

    @isTest
    static void testComplexityExtracted() {
        String json = buildJson('high', new List<Map<String, Object>>{
            new Map<String, Object>{
                'SkillId' => SKILL_ID,
                'Skill Level' => 7.0,
                'Can Drop' => false,
                'Drop Level' => 0
            }
        });

        SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
        input.skillsJsonString = json;

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(
            new List<SkillRequirementProcessor.FlowInputs>{ input }
        );

        Assert.areEqual('high', outputs[0].complexity);
    }

    @isTest
    static void testSkillRequirementMapped() {
        String json = buildJson('medium', new List<Map<String, Object>>{
            new Map<String, Object>{
                'SkillId' => SKILL_ID,
                'Skill Level' => 5.0,
                'Can Drop' => false,
                'Drop Level' => 0
            }
        });

        SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
        input.skillsJsonString = json;

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(
            new List<SkillRequirementProcessor.FlowInputs>{ input }
        );

        List<SkillRequirement> reqs = outputs[0].skillRequirements;
        Assert.areEqual(1, reqs.size());
        Assert.areEqual(SKILL_ID, reqs[0].SkillId);
        Assert.areEqual(5, reqs[0].SkillLevel);
        Assert.isFalse(reqs[0].IsAdditionalSkill);
        Assert.areEqual(0, reqs[0].SkillPriority);
    }

    @isTest
    static void testCanDropSetsIsAdditionalAndPriority() {
        String json = buildJson('low', new List<Map<String, Object>>{
            new Map<String, Object>{
                'SkillId' => SKILL_ID,
                'Skill Level' => 2.0,
                'Can Drop' => true,
                'Drop Level' => 3
            }
        });

        SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
        input.skillsJsonString = json;

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(
            new List<SkillRequirementProcessor.FlowInputs>{ input }
        );

        SkillRequirement req = outputs[0].skillRequirements[0];
        Assert.isTrue(req.IsAdditionalSkill);
        Assert.areEqual(3, req.SkillPriority);
    }

    @isTest
    static void testMultipleSkills() {
        String json = buildJson('high', new List<Map<String, Object>>{
            new Map<String, Object>{ 'SkillId' => SKILL_ID,   'Skill Level' => 8.0, 'Can Drop' => false, 'Drop Level' => 0 },
            new Map<String, Object>{ 'SkillId' => SKILL_ID_2, 'Skill Level' => 1.0, 'Can Drop' => true,  'Drop Level' => 4 }
        });

        SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
        input.skillsJsonString = json;

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(
            new List<SkillRequirementProcessor.FlowInputs>{ input }
        );

        Assert.areEqual(2, outputs[0].skillRequirements.size());
    }

    @isTest
    static void testBulkification() {
        String json = buildJson('low', new List<Map<String, Object>>{
            new Map<String, Object>{ 'SkillId' => SKILL_ID, 'Skill Level' => 3.0, 'Can Drop' => false, 'Drop Level' => 0 }
        });

        List<SkillRequirementProcessor.FlowInputs> inputs = new List<SkillRequirementProcessor.FlowInputs>();
        for (Integer i = 0; i < 5; i++) {
            SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
            input.skillsJsonString = json;
            inputs.add(input);
        }

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(inputs);
        Assert.areEqual(5, outputs.size(), 'Should return one output per input');
    }

    @isTest
    static void testInvalidJsonHandledGracefully() {
        SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
        input.skillsJsonString = 'not valid json {{';

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(
            new List<SkillRequirementProcessor.FlowInputs>{ input }
        );

        Assert.areEqual(1, outputs.size(), 'Should still return an output record');
        Assert.isNull(outputs[0].complexity, 'Complexity should be null on parse failure');
        Assert.areEqual(0, outputs[0].skillRequirements.size(), 'No skill requirements on parse failure');
    }

    @isTest
    static void testEmptySkillsArray() {
        String json = '{"Complexity":"low","Skills":[]}';

        SkillRequirementProcessor.FlowInputs input = new SkillRequirementProcessor.FlowInputs();
        input.skillsJsonString = json;

        List<SkillRequirementProcessor.FlowOutputs> outputs = SkillRequirementProcessor.processSkillsJson(
            new List<SkillRequirementProcessor.FlowInputs>{ input }
        );

        Assert.areEqual('low', outputs[0].complexity);
        Assert.areEqual(0, outputs[0].skillRequirements.size());
    }
}
