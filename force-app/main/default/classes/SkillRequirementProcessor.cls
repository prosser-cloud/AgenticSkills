public class SkillRequirementProcessor {

    public class SkillData {
        public String SkillId;
        public String Label;
        public String SkillLevel;
        public String Reasoning;
        public String CanDrop;
        public String DropLevel;
    }

    public class FlowInputs {
        @InvocableVariable(label='Skills JSON String' description='JSON string containing skill data')
        public String skillsJsonString;
    }

    public class FlowOutputs {
        @InvocableVariable(label='Skill Requirements' description='Collection of SkillRequirement records')
        public List<SkillRequirement> skillRequirements;

        @InvocableVariable(label='Complexity' description='Complexity level from the request')
        public String complexity;
    }

    @InvocableMethod(label='Process Skills JSON' description='Processes skills JSON string and returns SkillRequirement records')
    public static List<FlowOutputs> processSkillsJson(List<FlowInputs> inputs) {
        List<FlowOutputs> outputs = new List<FlowOutputs>();

        for (FlowInputs input : inputs) {
            FlowOutputs output = new FlowOutputs();
            output.skillRequirements = new List<SkillRequirement>();

            try {
                Map<String, Object> jsonMap = (Map<String, Object>) JSON.deserializeUntyped(input.skillsJsonString);

                // Extract complexity from root level
                output.complexity = (String) jsonMap.get('Complexity');

                // Extract skills array
                List<Object> skillsList = (List<Object>) jsonMap.get('Skills');

                if (skillsList != null) {
                    for (Object skillObj : skillsList) {
                        Map<String, Object> skillMap = (Map<String, Object>) skillObj;

                        SkillRequirement skillReq = new SkillRequirement();
                        skillReq.SkillId = (String) skillMap.get('SkillId');
                        skillReq.SkillLevel = (Decimal) skillMap.get('Skill Level');

                        Boolean canDrop = (Boolean) skillMap.get('Can Drop');
                        skillReq.IsAdditionalSkill = canDrop;
                        skillReq.SkillPriority = canDrop == true ? (Integer) skillMap.get('Drop Level') : 0;

                        output.skillRequirements.add(skillReq);
                    }
                }
            } catch (Exception e) {
                System.debug('Error processing skills JSON: ' + e.getMessage());
            }

            outputs.add(output);
        }

        return outputs;
    }
}