export class AIProvider {
  get isConfigured() {
    throw new Error('isConfigured must be implemented by an AI provider');
  }

  async streamChat(_messages, _signal) {
    throw new Error('streamChat must be implemented by an AI provider');
  }
}
