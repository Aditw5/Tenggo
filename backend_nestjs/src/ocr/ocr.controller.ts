import {
  Controller,
  Post,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { FirebaseAuthGuard } from '../common/guards/firebase-auth.guard';
import { OcrService } from './ocr.service';

@UseGuards(FirebaseAuthGuard)
@Controller('ocr')
export class OcrController {
  constructor(private readonly ocrService: OcrService) {}

  @Post('extract')
  @UseInterceptors(
    FileInterceptor('image', {
      limits: { files: 1, fileSize: 10 * 1024 * 1024 },
    }),
  )
  extract(@UploadedFile() file?: Express.Multer.File) {
    return this.ocrService.extract(file);
  }
}
