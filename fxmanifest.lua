fx_version 'cerulean'
game 'gta5'
author 'arduinodenis.it'
description 'ArDenHub DisableNPC 2.0 - ESX-QBcore-Qbox'
version '2.0.0'
lua54 'yes'

shared_scripts {
    'shared/config.lua'
}

client_scripts {
    'client/state.lua',
    'client/zones.lua',
    'client/performance.lua',
    'client/cleanup.lua',
    'client/control.lua',
    'client/main.lua'
}

server_scripts {
    'server/permissions.lua',
    'server/main.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/app.css',
    'ui/app.js',
    'settings.json',
}