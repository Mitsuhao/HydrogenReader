import { worker, MessageEvents, ThreadWorkerGlobalScope } from '@kit.ArkTS';
import { ReplaceReply, ReplaceWork, replaceText } from '../core/book/ReplaceRule';

const port: ThreadWorkerGlobalScope = worker.workerPort;
port.onmessage = (event: MessageEvents): void => {
  const work = event.data as ReplaceWork;
  let reply: ReplaceReply;
  try {
    reply = { text: replaceText(work), error: '' };
  } catch (error) {
    reply = { text: '', error: error instanceof Error ? error.message : '表达式无效' };
  }
  port.postMessage(reply);
};
