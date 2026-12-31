import { fileIo as fs } from '@kit.CoreFileKit';
import { Book } from './Book';

export function readBook(dir: string): Book {
  const path = dir + '/plans.json';
  if (!fs.accessSync(path)) return new Book();
  const b = JSON.parse(fs.readTextSync(path)) as Book;
  if (!Array.isArray(b.plans) || !Array.isArray(b.history) || !Array.isArray(b.tickets)
    || !Number.isInteger(b.serial)) throw new Error('Invalid local data');
  return b;
}

export function saveBook(dir: string, b: Book): void {
  const path = dir + '/plans.json';
  const tmp = path + '.writing';
  const file = fs.openSync(tmp, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
  try {
    const value = JSON.stringify(b);
    fs.writeSync(file.fd, value);
    fs.fsyncSync(file.fd);
  } finally {
    fs.closeSync(file);
  }
  if (fs.readTextSync(tmp) !== JSON.stringify(b)) throw new Error('Incomplete save');
  fs.renameSync(tmp, path);
}
