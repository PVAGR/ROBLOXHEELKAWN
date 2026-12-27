"""Creator-inspired conversational scope, not a factual verifier or a new neural mode."""
import re

PREFIX=re.compile(r'^(Evidence|Reasoning|Creation|Mixed) mode:\s*',re.I)
POLICY=(
    'Keep evidence, inference and imagination distinct, without restricting ordinary creative dialogue. '
    'A stored teaching is an attributed statement, not independently verified truth. '
    'When asked only to recall an identifier or recorded value, give that value directly; do not invent its function, origin, or significance. '
    'If asked about its meaning and none is documented, say the meaning is unspecified. '
    'You cannot inspect your complete training corpus: do not claim a term is absent from it or that you searched it. '
    'For unfamiliar topics say what you do and do not know. Clearly qualify guesses, deductions from assumptions, fictional premises and proposed mechanisms. '
    'Hypothetical premises and model replies are not observations or new established teachings. '
    'Use plain natural language; label uncertain or invented material where the distinction matters, not every sentence. '
    'Respect creative freedom: propose possibilities without asserting them as fact.'
)
INSTRUCTIONS={
    'evidence':'Answer within the available attributed records and ordinary known facts; distinguish the two. If support is missing, say so. Do not invent a source or claim verification. If proposing an inference, label it.',
    'reasoning':'Reason conditionally from stated premises. Distinguish assumptions from deductions and observations; identify what would invalidate the conclusion. Do not treat premises as verified facts.',
    'creation':'Explore imaginative possibilities freely within the requested fictional or hypothetical frame. Mark invented premises and consequences as such. Separate any claims about the real world from fictional world rules. Do not claim empirical verification of the construct.',
    'mixed':'Combine attributed knowledge, reasoning and imaginative possibilities as useful. Make their boundaries clear; no forced headings or required agreement.'
}
LABELS={
    'evidence':'Evidence-focused inquiry',
    'reasoning':'Conditional reasoning',
    'creation':'Hypothetical / creative exploration',
    'mixed':'Mixed inquiry'
}

def requested(text):
    m=PREFIX.match(text.strip())
    return m.group(1).lower() if m else None

def body(text):
    return PREFIX.sub('',text.strip(),count=1).strip()

def instruction(mode):
    return POLICY+(' Requested conversational scope: '+INSTRUCTIONS[mode] if mode else '')

def label(mode):
    return '[Requested scope: '+LABELS[mode]+'; label is not independent verification.]'
