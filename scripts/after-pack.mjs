// electron-builder afterPack hook
// 未签名的 Electron 会被 macOS XProtect 判定为可疑二进制并实时删除，
// 表现为「.app 刚生成就消失」或启动后立即退出。这里统一做 ad-hoc 签名并清除隔离属性。
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

export default async function afterPack(context) {
  if (context.electronPlatformName !== "darwin") return;

  const appName = context.packager.appInfo.productFilename;
  const appPath = path.join(context.appOutDir, `${appName}.app`);
  if (!fs.existsSync(appPath)) {
    throw new Error(`afterPack: 找不到 ${appPath}`);
  }

  try {
    execFileSync("xattr", ["-cr", appPath], { stdio: "inherit" });
  } catch {
    // 没有隔离属性时会返回非零，忽略
  }

  execFileSync("codesign", ["--force", "--deep", "--sign", "-", appPath], { stdio: "inherit" });
  console.log(`  • ad-hoc signed  ${appPath}`);
}
