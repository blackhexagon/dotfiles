<?php

// Fallback PHP CS Fixer config for projects without their own
// .php-cs-fixer.php / .php-cs-fixer.dist.php. Used by lua/plugins/php.lua.

return (new PhpCsFixer\Config())
    // PHP CS Fixer refuses to run on PHP versions newer than it supports
    // (mise "latest" can be ahead of it).
    ->setUnsupportedPhpVersionAllowed(true)
    ->setRules(['@Symfony' => true])
    ->setUsingCache(false);
