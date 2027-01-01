// Answers pnpm in place of npm's registry, from a folder, and tells the address
// by writing it in a file.
import { createReadStream, globSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import { join } from "node:path";
import process from "node:process";

const [folder, told] = process.argv.slice(2);

/** Every package by the address that it is asked for at. */
const packages = new Map(
  globSync("**/*.tgz", { cwd: folder }).map((path) => [
    `/${path}`,
    join(folder, path),
  ]),
);

const server = createServer((request, response) => {
  const file = packages.get(decodeURIComponent(request.url));
  if (file) {
    createReadStream(file).pipe(response);
  } else {
    console.error(`The registry has no ${request.url}`);
    response.writeHead(404).end();
  }
});
server.listen(0, "127.0.0.1", () => {
  writeFileSync(told, `http://127.0.0.1:${server.address().port}/`);
});
