# Introduction
For WebUI, all the dependent third party npm modules are stored in 
[contrail-ui-third-party-cache](https://github.com/Juniper/contrail-ui-third-party-cache) repo. This is the cache repo for all UI third-party modules used in contrail-cloud project.

In jws/webui directory, the below command fetches all the npm third-party modules from the above repo

``
npm install
``

This command internally fetches the packages as defined in packages.json and packages_dev.json file under webui/third-party directory.

Lookup of dependencies and devDependencies are overridden by install script in package.json
```
    "scripts": {
        "fetchpkgs:prod": "go run ../tools/jws_util/main.go fetch-packages --json-file ./third-party/packages.json",
        "fetchpkgs:dev": "go run ../tools/jws_util/main.go fetch-packages --json-file ./third-party/packages_dev.json",
        "postfetchpkgs": "bash ./third-party/post_fetch_pkgs.sh",
        "install": "npm run fetchpkgs:prod; npm run fetchpkgs:dev; npm run postfetchpkgs",
```

# How to add new third party modules
To add new third-party npm modules we should do below:
## 1.  Identify if the package is platform dependent
Usually if a npm module or its dependency uses some shared library which is platform dependent, then it is assumed to be platform dependent. ```npm install ``` internally downloads the package and its dependencies, in this process, it compiles and generates platform dependent object files if any.

If you want to add new npm module, you can check inside below:
```
find . -type f -name '*.gyp'
find . -type f -name '*.o'
```
If you find some node-module which does have any file matching above file types, then go to package.json of that module, and if you find "os" section, then that module is applicable only for that platform, rest it will be skipped, if multiple platforms mentioned, then you must assume it to be platform dependent.
 
But you must install across platforms and see if everything is fine with respect to your new module.
 
## 2. Platforms supported
In step 1, if found package to be platform dependent, then we must compile the same in below 4 platforms,

```MAC```, ```Red Hat```, ```CentOS```, ```Ubuntu```
and put them in corresponding directories inside [contrail-ui-third-party-cache](https://github.com/Juniper/contrail-ui-third-party-cache/tree/master/common/npm-sources) repo.

## 3. Compile and install new npm module

###  3.1 Install npm module
You can install a new npm module using:
```
npm run fetch-npm -- --name=<npmModule> [--version=<version>]
```
version is optional
Ex:
```
npm run fetch-npm -- --name=@types/karma --version=1.7.1
```
If you want to install using "npm install" instead of above ```fetch-npm``` utility, then do not install using "npm install" inside jws/webui directory.
Please refer [Points To Note](https://github.com/Juniper/jws/wiki/Web-dependency-package-management#points-to-note) Section for details.

### 3.2 Create tarball
To create a tarball for [contrail-ui-third-party-cache](https://github.com/Juniper/contrail-ui-third-party-cache) repo:

```
$tar czf <npm_module>-<version>.tar.gz <npm_module>
```
To calcualte the checksum on RedHat, CentOS, Ubuntu
```
$md5sum <npm_module>-<version>.tar.gz
```
and on MacOS
```
$md5 <npm_module>-<version>.tar.gz
```
Upload the tarball in [contrail-ui-third-party-cache](https://github.com/Juniper/contrail-ui-third-party-cache/tree/master/common/npm-sources) repo.

## 4. Update packages(_dev).json file
This json structure can be any of below:

If npm module is not platform dependent,
```
{
    "name": "reselect",
    "format": "npm-cached",
    "md5": "441365be3709e720b3734c0aedb50687",
    "url": "https://github.com/Juniper/contrail-ui-third-party-cache/raw/master/common/npm-sources/reselect-3.0.1.tar.gz"
}
```

If npm module is platform dependent
```
  {
    "name": "node-sass",
    "format": "npm-cached",
    "md5s": {
      "darwin": "9236d48549be09ad043a82bac81e9fe0",
      "ubuntu": "1e7dc9f82df46a454d29647b2baa2c00",
      "redhat": "2a8308bf10a27f6ab1100c75e280106b",
      "centos": "908b33623c4627e1d2e3ac4821cf8031",
      "other": "01121fff55fd2f701e9efd2c405d461c"
    },
    "url": "https://github.com/Juniper/contrail-ui-third-party-cache/raw/master/common/npm-sources/$distro/node-sass-4.5.3.tar.gz"
}
```

```name```    - specifies the npm package name without any version.
```format```  - either ```npm-cached``` or ```npm```. If ```npm-cached```, the cached copy must contain all the dependencies, if ```npm```, it should not contain the inside dependencies. Idea is we MUST align to keep it as npm-cached, not npm.
```md5s``` - contains the md5 values across all the platforms.```other``` signifies, if platform does not match with any of the listed in Section 2, then internally "npm install" of that package will be done with "--global-style" flag, so you must keep the file outside of platform named directory.
```url``` - specifies the tar.gz file location in cache repo.

Please note that above URL contains ```$distro``` keyword which gets replaced with either ```centos```, ```darwin```, ```redhat``` or ```ubuntu``` based on where it is being run.
So we need to keep all the platform dependent modules inside all these directories inside [here](https://github.com/Juniper/contrail-ui-third-party-cache/tree/master/common/npm-sources).

## 5. Add patch to npm module

$diff -Naur <old_file> <new_file>
Your diff file relative path should be with respect to webui path
    
An example of file path in the patch file:
    
```
--- node_modules/ajv/lib/keyword.js 2017-12-02 10:53:40.000000000 -0800
+++ node_modules/ajv/lib/keyword.js 2017-12-01 22:34:38.000000000 -0800
```
    
Note that internally patch is applied with strip 0, so npm patch file's apply-path MUST start with node_modules excluding trailing "/" character.
   
Once you are done with the patch file, keep that in webui/third-party directory.
Patch file naming conventions:
    
npmModuleName-version-patchVersion.patch
ex:
```ajv-5.3.0-1.patch```
    
Add the file name under patches section in package(/_dev).json.
Ex:
```
  {
    "name": "ajv",
    "format": "npm-cached",
    "md5": "367801b22336cdb2500325aef98e6a31",
    "patches": [
        "ajv-5.3.0-1.patch",
        "ajv-5.3.0-2.patch"
    ],
    "url": "https://github.com/Juniper/contrail-ui-third-party-cache/raw/master/common/npm-sources/ajv-5.3.0.tar.gz"
  }
```

## 6. Update node_modules/.bin directory
Check if your module creates a soft link to create a binary inside node_modules/.bin directory, then add your package binary soft link inside webui/third-party/post_fetch_pkgs.sh

## Points to Note
1. Do not try to install your new package using "npm install" inside jws/webui directory, npm deletes all the third-party modules if not defined in package.json and now we do not add dependencies here, but in webui/third-party/packages(_dev).json file
2. You MUST install new npm modules using "--global-style" flag enabled if by "npm install" command, default behavior of npm is to keep all the dependencies of a node-module in flat structure in stead of nested fashion, --global-style keeps them in nested form. Rather install using as described 
 [here](https://github.com/Juniper/jws/wiki/Web-dependency-package-management#3-compile-and-install-new-npm-module)