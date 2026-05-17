import { callClaude } from '../claude'
import type { Incident } from '@/types/aria'
import type { MonitorOutput } from './monitor'
import type { TriageOutput } from './triage'

export interface InvestigateOutput {
  root_cause: string
  contributing_factors: string[]
  confidence: number
  evidence: string[]
  chain_of_thought: string
}

export async function runInvestigateAgent(
  incident: Partial<Incident>,
  monitorOutput: MonitorOutput,
  triageOutput: TriageOutput
): Promise<InvestigateOutput> {
  const system = `You are ARIA's Investigate Agent — an expert SRE and security analyst performing deep root-cause analysis.
Your hallmark is transparency: you show every step of your reasoning process.
You never guess. You derive conclusions from evidence. You state your confidence explicitly.`

  const user = `Perform a deep root-cause investigation for this enterprise incident.

INCIDENT: ${incident.title}
SOURCE: ${incident.source}
SEVERITY: ${monitorOutput.severity}
RAW DATA: ${JSON.stringify(incident.raw_data, null, 2)}

MONITOR ANALYSIS:
- Signals: ${monitorOutput.signals.join(', ')}
- Summary: ${monitorOutput.summary}

TRIAGE ASSESSMENT:
- Blast radius: ${triageOutput.blast_radius}
- Affected systems: ${triageOutput.affected_systems.join(', ')}
- Urgency: ${triageOutput.urgency_score}/10
- Escalate: ${triageOutput.escalate_to_human}

Think step by step. Show your full reasoning chain. State what evidence supports each conclusion.

Structure your response as JSON:
{
  "chain_of_thought": "Step 1: [observation]. Step 2: [inference]. Step 3: [conclusion]... (full visible reasoning, 3-7 steps)",
  "root_cause": "The specific technical root cause",
  "contributing_factors": ["factor1", "factor2", "factor3"],
  "confidence": 0.0-1.0,
  "evidence": ["evidence item 1", "evidence item 2", "evidence item 3"]
}

Respond with ONLY valid JSON (no markdown).`

  const { text } = await callClaude(system, user, 2048)
  const cleaned = text.replace(/```json\n?|\n?```/g, '').trim()
  return JSON.parse(cleaned) as InvestigateOutput
}
