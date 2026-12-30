import { BadRequestException, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { mkdir, unlink, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';

const FOLDER = resolve(process.cwd(), 'uploads', 'photos');
const NAME = /^[0-9a-f-]{36}\.(jpg|png|webp)$/;
const URL_PREFIX = '/photos/';

/** What the file is, by its first bytes: a name and a type are only claims. */
function kindOf(file: Buffer): 'jpg' | 'png' | 'webp' | null {
  if (file.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff]))) return 'jpg';
  if (file.subarray(0, 8).toString('latin1') === '\x89PNG\r\n\x1a\n') {
    return 'png';
  }
  if (
    file.subarray(0, 4).toString('latin1') === 'RIFF' &&
    file.subarray(8, 12).toString('latin1') === 'WEBP'
  ) {
    return 'webp';
  }
  return null;
}

/** Where the picture is on disk, or null when the name is not one of ours. */
const pathOf = (name: string) => (NAME.test(name) ? join(FOLDER, name) : null);

/**
 * Deletes pictures by address, ignoring addresses that are not ours. Never
 * throws: a file left behind matters less than what the caller has done.
 */
export async function removePhotos(
  ...urls: (string | null | undefined)[]
): Promise<void> {
  for (const url of urls) {
    if (!url?.startsWith(URL_PREFIX)) continue;
    const path = pathOf(url.slice(URL_PREFIX.length));
    if (path) await unlink(path).catch(() => undefined);
  }
}

/**
 * Photos of products and people, kept on disk next to the receipts.
 *
 * Unlike a receipt, a photo is shown to anyone who has its address: the app
 * loads it as an ordinary picture. The address is random, so it cannot be
 * guessed from another one.
 */
@Injectable()
export class PhotosService {
  /** Stores the picture and returns its address, relative to the API. */
  async save(file: Buffer): Promise<string> {
    const kind = kindOf(file);
    if (!kind) {
      throw new BadRequestException('Нужна фотография: JPG, PNG или WebP');
    }
    const name = `${randomUUID()}.${kind}`;
    await mkdir(FOLDER, { recursive: true });
    await writeFile(join(FOLDER, name), file);
    return URL_PREFIX + name;
  }

  pathOf(name: string): string | null {
    return pathOf(name);
  }
}
