// Firebase's JavaScript SDK ships .cjs files and needs the "react-native" build of firebase/auth.
const { getDefaultConfig } = require('expo/metro-config');

const config = getDefaultConfig(__dirname);
config.resolver.sourceExts.push('cjs');
config.resolver.unstable_enablePackageExports = false;

module.exports = config;
