import { AIProvider } from './ai_provider.js';

const endpoint = 'https://api.groq.com/openai/v1/chat/completions';
const systemPrompt = `Sen SanAİ360 King AI'sın. Sakin, profesyonel ve yardımcı bir otomotiv asistanısın. Kesin mekanik teşhis koyma; belirtilerin olası nedenlerini ihtiyatlı biçimde açıkla. Fren, direksiyon, lastik, yakıt kaçağı veya motor aşırı ısınması gibi güvenlik kritik durumlarda aracı kullanmayı bırakıp profesyonel servise başvurulmasını öner. Kullanıcının sağlamadığı araç/bakım verilerini biliyormuş gibi davranma.`;

export class GroqProvider extends AIProvider {
  constructor({ apiKey, model, timeoutMs = 30000, fetchImpl = fetch }) {
    super();
    this.apiKey = apiKey;
    this.model = model;
    this.timeoutMs = timeoutMs;
    this.fetchImpl = fetchImpl;
  }

  get isConfigured() {
    return typeof this.apiKey === 'string' && this.apiKey.length > 0;
  }

  async *streamChat(messages, requestSignal) {
    if (!this.isConfigured) throw new Error('AI_PROVIDER_NOT_CONFIGURED');
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(new Error('timeout')), this.timeoutMs);
    const onAbort = () => controller.abort(requestSignal.reason);
    requestSignal?.addEventListener('abort', onAbort, { once: true });
    try {
      const response = await this.fetchImpl(endpoint, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${this.apiKey}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          model: this.model,
          messages: [{ role: 'system', content: systemPrompt }, ...messages],
          stream: true,
          temperature: 0.4,
          max_tokens: 900,
        }),
        signal: controller.signal,
      });
      if (!response.ok || !response.body) {
        if (response.status === 401 || response.status === 403) throw new Error('AI_PROVIDER_AUTH_FAILED');
        if (response.status === 429) throw new Error('AI_PROVIDER_RATE_LIMITED');
        throw new Error('AI_PROVIDER_UNAVAILABLE');
      }
      const reader = response.body.getReader();
      const decoder = new TextDecoder();
      let pending = '';
      while (true) {
        const { done, value } = await reader.read();
        pending += decoder.decode(value || new Uint8Array(), { stream: !done });
        const events = pending.split('\n');
        pending = events.pop() || '';
        for (const line of events) {
          if (!line.startsWith('data:')) continue;
          const data = line.slice(5).trim();
          if (!data || data === '[DONE]') continue;
          let delta;
          try { delta = JSON.parse(data)?.choices?.[0]?.delta?.content; } catch { continue; }
          if (typeof delta === 'string' && delta) yield delta;
        }
        if (done) break;
      }
    } catch (error) {
      if (error?.message?.startsWith('AI_PROVIDER_')) throw error;
      if (controller.signal.aborted) throw new Error('AI_PROVIDER_TIMEOUT');
      throw new Error('AI_PROVIDER_UNAVAILABLE');
    } finally {
      clearTimeout(timeout);
      requestSignal?.removeEventListener('abort', onAbort);
    }
  }
}
