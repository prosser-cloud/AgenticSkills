# Agentic Skills — Generative AI Skill-Based Routing

A proof of concept for Genrative AI skill based routing. This project uses Agentforce generative AI to automatically analyze incoming customer work and route it to the best-matched service agent based on skills and complexity — replacing static rule-based routing with an LLM-driven decision.

---

## How it works

When a new Case, Voice Call, or Messaging Session arrives, the `Generative_Skill_Routing` omni-channel flow orchestrates the following:

1. **Collect context** — queries all available `Service_*` skills and serializes them to JSON
2. **Call the AI** — invokes the `Generative_Skill_Assignment` Agentforce prompt template (Gemini Pro 2.5), passing the work details and skill list
3. **AI analyzes the work** — reads the case snapshot, interaction history, attachment descriptions, call transcripts, and/or an agent transfer reason, then returns a JSON decision:
   ```json
   {
     "Complexity": "high",
     "Skills": [
       {
         "SkillId": "...",
         "Label": "Service_Kubernetes",
         "Skill Level": 8,
         "Reasoning": "Customer is debugging a pod scheduling issue across node pools",
         "Confidence": 92,
         "Can Drop": false,
         "Drop Level": 0
       },
       {
         "SkillId": "...",
         "Label": "Service_English",
         "Skill Level": 1,
         "Reasoning": "Work is written in English",
         "Confidence": 99,
         "Can Drop": true,
         "Drop Level": 4
       }
     ]
   }
   ```
4. **Parse and apply** — `SkillRequirementProcessor` (invocable Apex) deserializes the JSON into `SkillRequirement` records and extracts the complexity level
5. **Select a routing configuration** — the flow looks up the `QueueRoutingConfig` matching the complexity (`Service_Low/Medium/High_Complexity`) and routes the work
6. **Log the decision** — a `Routing_Detail__c` record is created storing the full JSON reasoning for audit

If the AI call fails or returns nothing, the flow falls back to a general `Generalist_Agent` skill so work is never stranded.

---

## Skill drop / graceful degradation

A key design is the **Can Drop** / **Drop Level** system. The AI marks optional skills as droppable and assigns them a priority bucket (1–4). Salesforce's routing engine automatically relaxes requirements over time:

| Drop Level | Removed after |
|---|---|
| 4 | 30 seconds |
| 3 | 60 seconds |
| 2 | 90 seconds |
| 1 | 120 seconds |

At least one skill is always kept non-droppable, ensuring the work eventually reaches an agent with a minimum viable skill set rather than waiting indefinitely. Language skills are always marked droppable (translation tooling covers the gap).

---

## Skill Level

Each selected skill includes a **Skill Level** (1–10) that expresses the depth of expertise needed:

- **1–3** — basic familiarity (e.g., knows what Windows is)
- **7–10** — deep expertise (e.g., knows how an OS kernel works)

The AI derives this from the complexity of the customer's ask, not from a fixed rule.

---

## Components

### Flows
| Flow | Purpose |
|---|---|
| `Generative_Skill_Routing` | Main orchestrator — triggered on new work, runs the full AI routing pipeline |
| `Describe_Files` | Generates descriptions of file attachments for AI grounding |
| `Prompt_Describe_Case_Attachments` | Feeds attachment descriptions into the prompt template |

### GenAI Prompt Templates
| Template | Purpose |
|---|---|
| `Generative_Skill_Assignment` | Core prompt — analyzes work and returns skill assignments (Gemini Pro 2.5, v11 active) |
| `Describe_Files` | Describes binary/image attachments for inclusion in the routing prompt |

### Apex
| Class | Purpose |
|---|---|
| `SkillRequirementProcessor` | Invocable action — deserializes AI JSON, builds `SkillRequirement` records, extracts complexity |
| `SerializeSObjectToJSON` | Invocable action — converts Skill SObjects (or collections) to JSON string for LLM input |

### Custom Object
**`Routing_Detail__c`** — one record per routing decision, storing the full AI response JSON and linking back to the originating Case, Voice Call, or Messaging Session.

### Skills (34 total)
Pre-configured skills the AI selects from:

| Category | Skills |
|---|---|
| Languages | English, Spanish, French, German, Brazilian Portuguese |
| Cloud | AWS, Azure, Google Cloud, Hybrid Infrastructure |
| Infrastructure | Linux, Windows, Kubernetes, Docker, Container Orchestration |
| Application | API Authentication, Data Migration, Integration Support, Performance Optimization, Schema Validation |
| Financial | Financial Transactions, Mobile Deposit, Regulatory Compliance |
| Products | NovaSweep, StarForge, VoidWatch, GalaxyInsights, NebulaFlow, CosmicHarvest, OrbitTrace, StellarScout |
| General | Customer Success, Troubleshooting, Setup/Configuration, Implementation, Licensing, General Support |

### Queue Routing Configs
Three `QueueRoutingConfig` records using `LEAST_ACTIVE` routing — one per complexity tier:
- `Service_Low_Complexity`
- `Service_Medium_Complexity`
- `Service_High_Complexity`

---

## Data flow

```
Incoming Work (Case / Voice Call / Messaging Session)
        │
        ▼
Generative_Skill_Routing Flow
        │
        ├─ Query all Service_* Skills
        ├─ Serialize skills to JSON (SerializeSObjectToJSON)
        │
        ├─ Branch by work type ──────────────────────────────────┐
        │   Case: snapshot + interactions + attachments          │
        │   Voice: transcript + call reason                      │
        │   Messaging: transcript                                │
        │   All: optional agentTransferReason                   │
        │                                                        ▼
        ├─ Call Generative_Skill_Assignment prompt     (AI decision)
        │
        ├─ Create Routing_Detail__c (log JSON)
        │
        ├─ SkillRequirementProcessor (parse JSON → SkillRequirements + Complexity)
        │
        ├─ Lookup QueueRoutingConfig by Complexity
        │
        └─ Add SkillRequirements → route to queue
               │
               └─ (fallback: Generalist_Agent skill if AI fails)
```

---

## Prerequisites

- Salesforce org with **Omni-Channel** and **Skill-Based Routing** enabled
- **Agentforce Generative AI** enabled
- Service Cloud Voice and/or Messaging for Salesforce (for voice/messaging channels)


---

## Project structure

```
force-app/main/default/
├── classes/
│   ├── SerializeSObjectToJSON.cls
│   └── SkillRequirementProcessor.cls
├── flows/
│   ├── Generative_Skill_Routing.flow-meta.xml
│   ├── Describe_Files.flow-meta.xml
│   └── Prompt_Describe_Case_Attachments.flow-meta.xml
├── genAiPromptTemplates/
│   ├── Generative_Skill_Assignment.genAiPromptTemplate-meta.xml
│   └── Describe_Files.genAiPromptTemplate-meta.xml
├── objects/
│   └── Routing_Detail__c/
├── queueRoutingConfigs/
│   ├── Service_Low_Complexity.queueRoutingConfig-meta.xml
│   ├── Service_Medium_Complexity.queueRoutingConfig-meta.xml
│   └── Service_High_Complexity.queueRoutingConfig-meta.xml
└── skills/
    └── (34 skill definitions)
```

---

## Disclaimer

This project is provided as a **proof of concept only** and is intended to serve as a reference and starting point for building your own generative AI skill-based routing solutions. It is not intended for direct use in production environments.

This code is provided as-is, without warranty of any kind. It has not been hardened for scale, security review, or enterprise deployment. Skills, prompt templates, routing configurations, and data models are illustrative and should be reviewed, tested, and adapted to fit your specific business requirements before any production use.


This project is an independent, personal proof of concept and is **not an official Salesforce product**. It has not been officially tested, endorsed, or approved by Salesforce. Use of the Salesforce name and platform references is purely descriptive.
