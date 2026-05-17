import { callGeminiFlash } from '../gemini'
import type { Incident } from '@/types/aria'

export interface MonitorOutput {
  type: string
  severity: string
  signals: string[]
  summary: string
  confidence: number
}

export async function runMonitorAgent(incident: Partial<Incident>): Promise<MonitorOutput> {
  const prompt = `You are ARIA's Monitor Agent — the real-time alert classifier for enterprise incident response.

Analyze this incoming alert and respond with ONLY valid JSON (no markdown, no explanation):

Alert:
${JSON.stringify(incident.raw_data, null, 2)}
Title: ${incident.title}
Source: ${incident.source}

Respond with:
{
  "type": "database|security|api|compliance|service",
  "severity": "critical|high|medium|low",
  "signals": ["key signal 1", "key signal 2", "key signal 3"],
  "summary": "One sentence: what is happening and why it matters",
  "confidence": 0.0-1.0
}`

  const raw = await callGeminiFlash(prompt)
  const cleaned = raw.replace(/```json\n?|\n?```/g, '').trim()
  return JSON.parse(cleaned) as MonitorOutput
}
