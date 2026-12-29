import { parseImportFile } from './import-file';

// Entry point of the child process started by import-file-sandbox.ts: takes
// one file, answers with what is in it, and exits.
process.once('message', (file: Buffer) => {
  void parseImportFile(file).then((outcome) =>
    process.send!(outcome, () => process.exit()),
  );
});
