#!/bin/bash

function usage {
    echo Usage:
    echo ./install-npm-package.sh package-name [version]
    exit 1
}

NPM_PACKAGE_NAME=$1

if [ -z "$2" ]; then
    NPM_PACKAGE_VERSION=$(npm view $NPM_PACKAGE_NAME version)
else
    NPM_PACKAGE_VERSION=$2
fi


[ -z "$NPM_PACKAGE_NAME" ] && usage
[ -z "$NPM_PACKAGE_VERSION" ] && usage

echo "$NPM_PACKAGE_NAME" | grep -q / 
if [ $? -eq 0 ]; then
    RED='\033[0;31m'
    NC='\033[0m' # No Color
    printf "${RED}You are trying to install a scoped package. Pay extra attention to file/branch namesand tar contents${NC}"
fi


TAR_FILE_NAME=$(echo $NPM_PACKAGE_NAME-$NPM_PACKAGE_VERSION.tar.gz | awk '{ gsub("/", "@", $1); print $1 }')

printf "\n"
echo Installing $NPM_PACKAGE_NAME@$NPM_PACKAGE_VERSION in /tmp
cd /tmp
npm install --global-style $NPM_PACKAGE_NAME@$NPM_PACKAGE_VERSION

printf "\n"
echo Creating the tar archive
cd node_modules
cd $(dirname $NPM_PACKAGE_NAME)
tar -czf /tmp/$TAR_FILE_NAME $(basename $NPM_PACKAGE_NAME)

printf "\n"
echo Created the tar at /tmp/$TAR_FILE_NAME that contains the directory $(basename $NPM_PACKAGE_NAME)
echo Please verify that the tar has a correct name and contents. Press any key to continue...
read

printf "\n"
cd $GOPATH/src/github.com/Juniper
if [[ -d contrail-ui-third-party-cache ]]; then
    echo contrail-ui-third-party-cache exists, pulling latest changes
    cd contrail-ui-third-party-cache
    git checkout master
    git pull
else
    echo Cloning the contrail-ui-third-party-cache repository
    git clone git@github.com:Juniper/contrail-ui-third-party-cache.git
    cd contrail-ui-third-party-cache
fi

printf "\n"
echo Copying the tar and committing it

git checkout -b $NPM_PACKAGE_NAME-$NPM_PACKAGE_VERSION
cp /tmp/$TAR_FILE_NAME common/npm-sources/
git add common/npm-sources
git commit -m "Add $NPM_PACKAGE_NAME@$NPM_PACKAGE_VERSION"
git push origin -u $NPM_PACKAGE_NAME-$NPM_PACKAGE_VERSION
git checkout master
printf "\n"

echo Create a pull request at https://github.com/Juniper/contrail-ui-third-party-cache/pulls
echo Branch $NPM_PACKAGE_NAME-$NPM_PACKAGE_VERSION to master
printf "\n"

printf "Add the following to third_party/packages.json or third_party/packages_dev.json in contrail-ui:\n"
echo "{
  \"name\": \"$NPM_PACKAGE_NAME\",
  \"format\": \"npm-cached\",
  \"md5\": \"$(md5sum /tmp/$TAR_FILE_NAME | awk '{print $1;}')\",
  \"url\": \"https://github.com/Juniper/contrail-ui-third-party-cache/raw/master/common/npm-sources/$TAR_FILE_NAME\"
}"
printf "\n"

echo Press any key to continue...
read

echo Verifying the installation
cd $GOPATH/src/github.com/Juniper/contrail-ui
npm install
echo The next command should show the contents of the package\'s directory
ls node_modules/$NPM_PACKAGE_NAME

echo Press any key to continue...
read

echo Removing the tar from /tmp
rm /tmp/$TAR_FILE_NAME

