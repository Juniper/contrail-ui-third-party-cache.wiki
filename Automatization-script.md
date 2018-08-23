[install-npm-package.sh](files/install-npm-package.sh)

Be extremely careful when installing scoped packages (such as `@types/*`). The script should work, but verify the correctness yourself.

## Usage

```bash
./install-npm-package.sh package-name [version]
```

The script will fetch the **latest version** if not given a specific one.

Make sure to allow script's execution after downloading it:

```bash
chmod u+x install-npm-package.sh
```