import { BookSource } from './BookSource';
import { SourceVerificationRequest, SourceVerificationResult } from './BookSourceVerification';

interface ReaderVerificationSession {
  source: BookSource;
  request: SourceVerificationRequest;
  resolve: (result: SourceVerificationResult) => void;
  reject: (error: Error) => void;
  cancel?: (message: string) => void;
}

/** 在同一个 Ability 进程内把规则的验证请求交给现有 ArkUI 页面。 */
export class ReaderVerificationRoute {
  private static session: ReaderVerificationSession | null = null;

  static start(source: BookSource, request: SourceVerificationRequest): Promise<SourceVerificationResult> {
    if (ReaderVerificationRoute.session !== null) {
      throw new Error('已有书源验证正在进行');
    }
    return new Promise<SourceVerificationResult>((resolve, reject) => {
      ReaderVerificationRoute.session = { source: source, request: request, resolve: resolve, reject: reject };
    });
  }

  static pending(): ReaderVerificationSession | null {
    return ReaderVerificationRoute.session;
  }

  static complete(session: ReaderVerificationSession, result: SourceVerificationResult): void {
    if (ReaderVerificationRoute.session !== session) return;
    ReaderVerificationRoute.session = null;
    session.resolve(result);
  }

  static fail(session: ReaderVerificationSession, error: Error): void {
    if (ReaderVerificationRoute.session !== session) return;
    ReaderVerificationRoute.session = null;
    session.reject(error);
  }

  static cancel(message: string): void {
    const session: ReaderVerificationSession | null = ReaderVerificationRoute.session;
    if (session === null) return;
    ReaderVerificationRoute.fail(session, new Error(message));
    session.cancel?.(message);
  }
}
