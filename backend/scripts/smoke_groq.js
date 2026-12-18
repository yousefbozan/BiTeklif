import { config } from '../src/config.js';
import { GroqProvider } from '../src/groq_provider.js';

if (!config.groqApiKey) {
  console.error('Groq smoke test not run: GROQ_API_KEY is not configured.');
  process.exitCode = 2;
} else {
  const provider = new GroqProvider({
    apiKey: config.groqApiKey,
    model: config.groqModel,
    timeoutMs: config.timeoutMs,
  });
  let received = false;
  try {
    for await (const _delta of provider.streamChat([{ role: 'user', content: 'Yanıt olarak yalnızca OK yaz.' }])) {
      received = true;
    }
    console.log(`Groq API smoke test: ${received ? 'PASS' : 'FAIL'} (model configured; response content suppressed)`);
    if (!received) process.exitCode = 1;
  } catch (error) {
    console.error(`Groq API smoke test: FAIL (${error.message})`);
    process.exitCode = 1;
  }
}
