import { GroqProvider } from './groq_provider.js';

export function createAIProvider({ name, apiKey, model, timeoutMs }) {
  switch (name) {
    case 'groq':
      return new GroqProvider({ apiKey, model, timeoutMs });
    default:
      throw new Error('AI_PROVIDER_UNSUPPORTED');
  }
}
