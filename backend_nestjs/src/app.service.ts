import { Injectable } from '@nestjs/common';

@Injectable()
export class AppService {
  getHealth() {
    return {
      app: 'Tenggo API',
      status: 'ok',
      timestamp: new Date().toISOString(),
    };
  }
}
