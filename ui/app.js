const app = document.getElementById('app');
const settings = {};
const settingInputs = [...document.querySelectorAll('[data-setting]')];
const titles = {
    overview: 'Dashboard',
    population: 'Ped & Traffic',
    police: 'Police control',
    cleanup: 'Cleanup manager',
    zones: 'Zone manager'
};
let currentZone = 'Nessuna zona';
let resourceZones = [];
const rangeTimers = new Map();
const settingLabels = {
    enabled: 'Risorsa',
    pedsEnabled: 'Ped ambientali',
    pedDensity: 'Densità ped',
    scenarioDensity: 'Densità scenario',
    trafficEnabled: 'Traffico',
    vehicleDensity: 'Densità traffico',
    randomVehicleDensity: 'Densità veicoli casuali',
    parkedVehicleDensity: 'Densità veicoli parcheggiati',
    disableCops: 'Polizia NPC',
    disableDispatch: 'Dispatch',
    disableWantedLevel: 'Wanted level',
    disableRandomBoats: 'Barche casuali',
    disableGarbageTrucks: 'Camion nettezza',
    cleanupEnabled: 'Cleanup automatico',
    cleanupPeds: 'Cleanup ped',
    cleanupVehicles: 'Cleanup veicoli',
    cleanupRadius: 'Raggio cleanup'
};

function post(name, payload = {}) {
    return fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(payload)
    }).catch(() => undefined);
}

function displaySetting(key, value) {
    settings[key] = value;
    for (const input of document.querySelectorAll(`[data-setting="${key}"]`)) {
        if (input.type === 'checkbox') input.checked = value === true;
        else {
            input.value = value;
            const output = document.querySelector(`[data-output="${key}"]`);
            if (output) output.value = key === 'cleanupRadius' ? String(Math.round(value)) : Number(value).toFixed(2);
        }
    }
    const status = document.getElementById('resource-status');
    status.textContent = settings.enabled ? 'ATTIVA' : 'DISATTIVA';
    status.style.color = settings.enabled ? '#71dfa9' : '#f096a1';
    const statusOrb = document.querySelector('.status-orb');
    statusOrb.style.background = settings.enabled ? '#57d89b' : '#f096a1';
    statusOrb.style.boxShadow = settings.enabled ? '0 0 13px #57d89b77' : '0 0 13px #f096a177';
}

function renderSettings(nextSettings) {
    Object.assign(settings, nextSettings || {});
    for (const [key, value] of Object.entries(settings)) displaySetting(key, value);
}

function describeSetting(key, value) {
    if (typeof value === 'boolean') {
        const inverse = ['disableCops', 'disableDispatch', 'disableWantedLevel', 'disableRandomBoats', 'disableGarbageTrucks'];
        if (inverse.includes(key)) return value ? 'Disattivato' : 'Attivo';
        return value ? 'Attivo' : 'Disattivato';
    }

    return key === 'cleanupRadius' ? `${Math.round(value)} m` : Number(value).toFixed(2);
}

function renderValues(elementId, values) {
    const container = document.getElementById(elementId);
    container.replaceChildren();
    for (const [key, label] of Object.entries(settingLabels)) {
        if (values[key] === undefined) continue;
        const row = document.createElement('div');
        row.className = 'runtime-value';
        const name = document.createElement('span');
        name.textContent = label;
        const value = document.createElement('strong');
        value.textContent = describeSetting(key, values[key]);
        row.append(name, value);
        container.appendChild(row);
    }
}

function renderModules(settings) {
    const definitions = [
        ['Popolazione ped', settings.enabled && settings.pedsEnabled],
        ['Traffico', settings.enabled && settings.trafficEnabled],
        ['Polizia NPC', settings.enabled && !settings.disableCops],
        ['Dispatch', settings.enabled && !settings.disableDispatch],
        ['Wanted level', settings.enabled && !settings.disableWantedLevel],
        ['Barche casuali', settings.enabled && !settings.disableRandomBoats],
        ['Camion nettezza', settings.enabled && !settings.disableGarbageTrucks],
        ['Cleanup', settings.enabled && settings.cleanupEnabled]
    ];
    const container = document.getElementById('runtime-modules');
    container.replaceChildren();
    let activeCount = 0;
    for (const [label, active] of definitions) {
        if (active) activeCount += 1;
        const item = document.createElement('span');
        item.className = `module-status${active ? ' active' : ''}`;
        item.textContent = `${label}: ${active ? 'attivo' : 'inattivo'}`;
        container.appendChild(item);
    }
    document.getElementById('runtime-module-count').textContent = `${activeCount}/${definitions.length} MODULI`;
}

function setZone(zone) {
    const zoneState = zone && typeof zone === 'object' ? zone : { name: zone };
    currentZone = zoneState.name || 'Nessuna zona';
    document.getElementById('active-zone').textContent = currentZone;
    document.getElementById('overview-zone').textContent = currentZone;
    document.getElementById('runtime-zone').textContent = currentZone;
    document.getElementById('runtime-priority').textContent = zoneState.priority === undefined ? '—' : String(zoneState.priority);
    document.getElementById('runtime-zone-status').textContent = zoneState.name ? 'Profilo zona' : 'Globale';
    renderZones();
}

function renderRuntime(data) {
    const globalSettings = data.settings || {};
    renderSettings(globalSettings);
    renderValues('global-config', globalSettings);
    renderValues('effective-config', data.effective || globalSettings);
    renderModules(data.effective || globalSettings);
    resourceZones = data.zones || resourceZones;
    setZone(data.zone);
}

function renderZones() {
    const container = document.getElementById('zone-list');
    container.innerHTML = '';
    for (const zone of resourceZones) {
        const card = document.createElement('article');
        card.className = `zone-card${zone.name === currentZone ? ' current' : ''}`;
        const priority = Number(zone.priority) || 0;
        card.innerHTML = `<span class="zone-priority">PRIORITÀ ${priority}</span><span class="zone-symbol">◎</span><strong></strong><p></p>`;
        card.querySelector('strong').textContent = zone.name || 'Zona';
        card.querySelector('p').textContent = `Raggio ${Math.round(zone.radius || 0)} m · override ${Object.keys(zone.settings || {}).length}`;
        container.appendChild(card);
    }
}

function showSection(section) {
    for (const item of document.querySelectorAll('.nav-item')) item.classList.toggle('active', item.dataset.section === section);
    for (const page of document.querySelectorAll('.page-section')) page.classList.toggle('active', page.id === `section-${section}`);
    document.getElementById('page-title').textContent = titles[section] || titles.overview;
}

document.querySelectorAll('.nav-item').forEach(item => item.addEventListener('click', () => showSection(item.dataset.section)));
document.querySelectorAll('[data-go]').forEach(button => button.addEventListener('click', () => showSection(button.dataset.go)));
document.getElementById('close').addEventListener('click', () => {
    app.classList.remove('visible');
    app.setAttribute('aria-hidden', 'true');
    post('close');
});
document.getElementById('cleanup-now').addEventListener('click', () => post('cleanupNow'));

for (const input of settingInputs) {
    const sendUpdate = () => {
        const value = input.type === 'checkbox' ? input.checked : Number(input.value);
        displaySetting(input.dataset.setting, value);
        post('updateSetting', { key: input.dataset.setting, value });
    };

    if (input.type === 'range') {
        input.addEventListener('input', () => {
            const value = Number(input.value);
            displaySetting(input.dataset.setting, value);
            clearTimeout(rangeTimers.get(input));
            rangeTimers.set(input, setTimeout(sendUpdate, 125));
        });
        input.addEventListener('change', () => {
            clearTimeout(rangeTimers.get(input));
            sendUpdate();
        });
    } else {
        input.addEventListener('change', sendUpdate);
    }
}

window.addEventListener('message', event => {
    const message = event.data || {};
    if (message.action === 'open') {
        app.classList.add('visible');
        app.setAttribute('aria-hidden', 'false');
        renderRuntime(message.data);
    } else if (message.action === 'runtime') {
        renderRuntime(message.data);
    } else if (message.action === 'zone') {
        setZone(message.data);
    } else if (message.action === 'performance') {
        const data = message.data || {};
        document.getElementById('fps').textContent = data.fps ?? '--';
        document.getElementById('frame-time').textContent = Number(data.frameTime || 0).toFixed(1);
        document.getElementById('ped-count').textContent = data.peds ?? '--';
        document.getElementById('vehicle-count').textContent = data.vehicles ?? '--';
    }
});

document.addEventListener('keydown', event => {
    if (event.key === 'Escape' && app.classList.contains('visible')) {
        app.classList.remove('visible');
        app.setAttribute('aria-hidden', 'true');
        post('close');
    }
});
