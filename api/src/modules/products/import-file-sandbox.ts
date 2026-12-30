import { BadRequestException, Logger } from '@nestjs/common';
import { fork } from 'node:child_process';
import type {
  ImportFileOutcome,
  ImportFileProblem,
  ParsedFile,
} from './import-file';

const PROCESS_FILE = require.resolve('./import-file.process');
/** Heap of the child process. A real file with 10 000 products fits in it. */
const MEMORY_MB = 192;
const TIMEOUT_MS = 10_000;

/** The code is for the app, which has its own text for each reason. */
const TOO_COMPLEX = {
  code: 'IMPORT_TOO_COMPLEX',
  message:
    'Не удалось прочитать таблицу: в ней слишком сложное оформление. Скопируйте товары в наш шаблон и загрузите его',
};

const REFUSALS: Record<ImportFileProblem, { code: string; message: string }> = {
  'not-xlsx': {
    code: 'IMPORT_NOT_EXCEL',
    message:
      'Не удалось открыть файл. Сохраните таблицу в формате Excel (.xlsx) и загрузите её снова',
  },
  'no-sheets': { code: 'IMPORT_EMPTY', message: 'Файл не содержит листов' },
  'too-much-data': {
    code: 'IMPORT_TOO_MUCH',
    message:
      'В файле слишком много данных. Оставьте только список товаров (до 1000 строк) и загрузите файл снова',
  },
};

const logger = new Logger('ImportFileSandbox');
let previous: Promise<unknown> = Promise.resolve();

/**
 * Reads an uploaded product file in a process of its own.
 *
 * ExcelJS turns some tiny records into huge structures: one merged range over
 * the whole sheet is 40 bytes in the file and 17 billion cells in memory. Such
 * a file runs the process out of memory or keeps it busy for minutes, and
 * neither can be caught or stopped from inside. A worker thread is not enough:
 * running out of memory in it can still end the whole API.
 *
 * Files are read one at a time, so that several of them together do not use up
 * the server's memory.
 */
export function readImportFile(
  file: Buffer,
  { timeoutMs = TIMEOUT_MS } = {},
): Promise<ParsedFile> {
  const reading = previous.then(() => runChild(file, timeoutMs));
  previous = reading.catch(() => undefined);
  return reading;
}

function runChild(file: Buffer, timeoutMs: number): Promise<ParsedFile> {
  return new Promise((resolve, reject) => {
    const child = fork(PROCESS_FILE, [], {
      // The child handles a stranger's file, so it gets none of our secrets.
      env: {},
      execArgv: [
        `--max-old-space-size=${MEMORY_MB}`,
        // Under Jest the sources are not compiled yet.
        ...(PROCESS_FILE.endsWith('.ts')
          ? ['-r', 'ts-node/register/transpile-only']
          : []),
      ],
      serialization: 'advanced',
      stdio: ['ignore', 'ignore', 'ignore', 'ipc'],
    });
    const timer = setTimeout(() => child.kill('SIGKILL'), timeoutMs);

    child.once('message', (outcome: ImportFileOutcome) => {
      if (!('problem' in outcome)) return resolve(outcome);
      if (outcome.detail) {
        logger.warn(`Import file is not readable: ${outcome.detail}`);
      }
      reject(new BadRequestException(REFUSALS[outcome.problem]));
    });
    // The process could not be started: our fault, not the file's.
    child.once('error', (e) => {
      clearTimeout(timer);
      reject(e);
    });
    child.once('exit', (code, signal) => {
      clearTimeout(timer);
      // Nothing below matters when the outcome has already arrived. A signal
      // means the file used up the memory or the time; a plain exit means the
      // process itself is broken, which is our fault and not the file's.
      reject(
        signal
          ? new BadRequestException(TOO_COMPLEX)
          : new Error(`Import process exited early with code ${code}`),
      );
    });
    child.send(file);
  });
}
