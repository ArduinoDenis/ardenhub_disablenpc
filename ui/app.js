const app = document.getElementById('app');
const settings = {};
const settingInputs = [...document.querySelectorAll('[data-setting]')];
const titles = {
    overview: 'Dashboard',
    population: 'Ped & Traffic',
    police: 'Police Control',
    cleanup: 'Cleanup Manager',
    zones: 'Zone Manager'
};
const presets = {
    zero: {
        enabled: true,
        pedsEnabled: false,
        pedDensity: 0.0,
        scenarioDensity: 0.0,
        trafficEnabled: false,
        vehicleDensity: 0.0,
        randomVehicleDensity: 0.0,
        parkedVehicleDensity: 0.0,
        disableCops: true,
        disableDispatch: true,
        disableWantedLevel: true,
        disableRandomBoats: true,
        disableGarbageTrucks: true
    },
    light: {
        enabled: true,
        pedsEnabled: true,
        pedDensity: 0.15,
        scenarioDensity: 0.15,
        trafficEnabled: true,
        vehicleDensity: 0.15,
        randomVehicleDensity: 0.15,
        parkedVehicleDensity: 0.0,
        disableCops: false,
        disableDispatch: true,
        disableWantedLevel: true,
        disableRandomBoats: true,
        disableGarbageTrucks: true
    },
    moderate: {
        enabled: true,
        pedsEnabled: true,
        pedDensity: 0.45,
        scenarioDensity: 0.45,
        trafficEnabled: true,
        vehicleDensity: 0.4,
        randomVehicleDensity: 0.35,
        parkedVehicleDensity: 0.25,
        disableCops: false,
        disableDispatch: false,
        disableWantedLevel: false,
        disableRandomBoats: false,
        disableGarbageTrucks: true
    },
    vanilla: {
        enabled: true,
        pedsEnabled: true,
        pedDensity: 1.0,
        scenarioDensity: 1.0,
        trafficEnabled: true,
        vehicleDensity: 1.0,
        randomVehicleDensity: 1.0,
        parkedVehicleDensity: 1.0,
        disableCops: false,
        disableDispatch: false,
        disableWantedLevel: false,
        disableRandomBoats: false,
        disableGarbageTrucks: false
    }
};
const settingLabels = {
    enabled: 'Risorsa',
    pedsEnabled: 'Ped ambientali',
    pedDensity: 'Densità ped',
    scenarioDensity: 'Ped da scenario',
    trafficEnabled: 'Traffico',
    vehicleDensity: 'Traffico stradale',
    randomVehicleDensity: 'Veicoli casuali',
    parkedVehicleDensity: 'Veicoli parcheggiati',
    disableCops: 'Blocca polizia NPC',
    disableDispatch: 'Disabilita dispatch',
    disableWantedLevel: 'Disabilita wanted',
    disableRandomBoats: 'Blocca barche casuali',
    disableGarbageTrucks: 'Blocca camion nettezza',
    cleanupEnabled: 'Cleanup automatico',
    cleanupPeds: 'Cleanup ped',
    cleanupVehicles: 'Cleanup veicoli',
    cleanupRadius: 'Raggio cleanup'
};

let currentZone = 'Nessuna zona';
let currentZoneData = {};
let resourceZones = [];
let zonesEnabled = true;
const rangeTimers = new Map();

function post(name, payload = {}) {
    return fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(payload)
    }).catch(() => undefined);
}

function showToast(message, tone = 'info') {
    const container = document.getElementById('toast-container');
    const toast = document.createElement('div');
    toast.className = `toast ${tone}`;
    toast.textContent = message;
    container.appendChild(toast);
    setTimeout(() => {
        toast.remove();
    }, 3200);
}

function updateSliderFill(input) {
    const min = Number(input.min || 0);
    const max = Number(input.max || 1);
    const val = Number(input.value || 0);
    const percent = max > min ? ((val - min) / (max - min)) * 100 : 0;
    input.style.setProperty('--progress', `${Math.max(0, Math.min(100, percent))}%`);
}

function formatSettingValue(key, value) {
    if (typeof value === 'boolean') {
        return value ? 'Attivo' : 'Disattivo';
    }
    if (key === 'cleanupRadius') {
        return `${Math.round(value)} m`;
    }
    return Number(value).toFixed(2);
}

function displaySetting(key, value) {
    settings[key] = value;
    for (const input of document.querySelectorAll(`[data-setting="${key}"]`)) {
        if (input.type === 'checkbox') {
            input.checked = value === true;
        } else {
            input.value = value;
            updateSliderFill(input);
            const output = document.querySelector(`[data-output="${key}"]`);
            if (output) {
                output.value = formatSettingValue(key, value);
            }
        }
    }
    updateStatusIndicators();
    updateActivePresetChips();
}

function updateStatusIndicators() {
    const enabled = settings.enabled === true;
    const status = document.getElementById('resource-status');
    const statusOrb = document.getElementById('status-orb');
    const pausedBanner = document.getElementById('paused-banner');

    status.textContent = enabled ? 'ATTIVA' : 'IN PAUSA';
    status.style.color = enabled ? 'var(--green)' : 'var(--yellow)';
    statusOrb.style.background = enabled ? 'var(--green)' : 'var(--yellow)';
    statusOrb.style.boxShadow = enabled
        ? '0 0 13px rgba(87, 216, 155, 0.6)'
        : '0 0 13px rgba(250, 204, 21, 0.6)';
    pausedBanner.hidden = enabled;

    const pedsActive = settings.pedsEnabled === true;
    const trafficActive = settings.trafficEnabled === true;
    const cleanupActive = settings.cleanupEnabled === true;

    const pedGroup = document.getElementById('ped-sliders-group');
    const trafficGroup = document.getElementById('traffic-sliders-group');
    pedGroup.classList.toggle('dimmed', !pedsActive || !enabled);
    trafficGroup.classList.toggle('dimmed', !trafficActive || !enabled);

    const pedsBadge = document.getElementById('peds-state-badge');
    pedsBadge.textContent = pedsActive ? 'ATTIVO' : 'DISATTIVO';
    pedsBadge.classList.toggle('active-tag', pedsActive);

    const trafficBadge = document.getElementById('traffic-state-badge');
    trafficBadge.textContent = trafficActive ? 'ATTIVO' : 'DISATTIVO';
    trafficBadge.classList.toggle('active-tag', trafficActive);

    const cleanupBadge = document.getElementById('cleanup-state-badge');
    cleanupBadge.textContent = cleanupActive ? 'ATTIVO' : 'DISATTIVO';
    cleanupBadge.classList.toggle('active-tag', cleanupActive);
}

function updateActivePresetChips() {
    for (const chip of document.querySelectorAll('[data-preset]')) {
        const preset = presets[chip.dataset.preset];
        if (!preset) continue;
        const matches = Object.entries(preset).every(([key, value]) => {
            if (typeof value === 'number') {
                return Math.abs(Number(settings[key]) - value) < 0.001;
            }
            return settings[key] === value;
        });
        chip.classList.toggle('active', matches);
    }
}

function renderSettings(nextSettings) {
    Object.assign(settings, nextSettings || {});
    for (const [key, value] of Object.entries(settings)) {
        displaySetting(key, value);
    }
}

function renderModules(effective) {
    const definitions = [
        ['Popolazione ped', effective.enabled && effective.pedsEnabled],
        ['Traffico', effective.enabled && effective.trafficEnabled],
        ['Polizia NPC', effective.enabled && !effective.disableCops],
        ['Dispatch', effective.enabled && !effective.disableDispatch],
        ['Wanted level', effective.enabled && !effective.disableWantedLevel],
        ['Barche casuali', effective.enabled && !effective.disableRandomBoats],
        ['Camion nettezza', effective.enabled && !effective.disableGarbageTrucks],
        ['Cleanup auto', effective.enabled && effective.cleanupEnabled]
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

    document.getElementById('runtime-module-count').textContent = `${activeCount}/${definitions.length} ATTIVI`;
}

function renderOverrideHints(zoneState, effective) {
    const zoneOverrides = (zoneState && zoneState.settings) || {};
    const preview = document.getElementById('zone-overrides-preview');
    preview.replaceChildren();

    const overrideEntries = Object.entries(zoneOverrides);
    if (overrideEntries.length === 0) {
        const empty = document.createElement('div');
        empty.className = 'override-empty';
        empty.textContent = 'Nessun override attivo in questa zona: tutti i parametri seguono la configurazione globale.';
        preview.appendChild(empty);
    } else {
        for (const [key, value] of overrideEntries) {
            const row = document.createElement('div');
            row.className = 'override-row';
            const label = document.createElement('span');
            label.textContent = settingLabels[key] || key;
            const val = document.createElement('strong');
            val.textContent = `${formatSettingValue(key, settings[key] ?? value)} → ${formatSettingValue(key, effective[key] ?? value)}`;
            row.append(label, val);
            preview.appendChild(row);
        }
    }

    for (const badge of document.querySelectorAll('[data-override]')) {
        const key = badge.dataset.override;
        if (zoneOverrides[key] !== undefined) {
            badge.hidden = false;
            badge.textContent = `Zona: ${formatSettingValue(key, zoneOverrides[key])}`;
        } else {
            badge.hidden = true;
            badge.textContent = '';
        }
    }
}

function setZone(zone, effective) {
    const zoneState = zone && typeof zone === 'object' ? zone : { name: zone };
    currentZoneData = zoneState;
    currentZone = zoneState.name || 'Nessuna zona';
    document.getElementById('active-zone').textContent = currentZone;
    document.getElementById('overview-zone').textContent = currentZone;
    document.getElementById('runtime-priority').textContent = zoneState.priority === undefined ? '—' : String(zoneState.priority);
    const statusPill = document.getElementById('runtime-zone-status');
    statusPill.textContent = zoneState.name ? 'Profilo zona' : 'Globale';
    statusPill.classList.toggle('active-tag', Boolean(zoneState.name));
    renderOverrideHints(zoneState, effective || settings);
    renderZones();
}

function renderZones() {
    const container = document.getElementById('zone-list');
    container.replaceChildren();

    const zonesPill = document.getElementById('zones-enabled-pill');
    zonesPill.textContent = zonesEnabled ? 'ZONE ATTIVE' : 'ZONE DISATTIVATE';
    zonesPill.classList.toggle('active-tag', zonesEnabled);

    if (!resourceZones.length) {
        const empty = document.createElement('article');
        empty.className = 'panel';
        empty.textContent = 'Nessuna zona configurata in shared/config.lua.';
        container.appendChild(empty);
        return;
    }

    for (const zone of resourceZones) {
        const isCurrent = zone.name === currentZone;
        const card = document.createElement('article');
        card.className = `zone-card${isCurrent ? ' current' : ''}`;

        const top = document.createElement('div');
        top.className = 'zone-card-top';

        const icon = document.createElement('span');
        icon.className = 'stat-icon yellow';
        icon.innerHTML = '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg>';

        const badges = document.createElement('div');
        badges.className = 'zone-badges';
        if (isCurrent) {
            const activeBadge = document.createElement('span');
            activeBadge.className = 'zone-active-badge';
            activeBadge.textContent = 'ATTIVA';
            badges.appendChild(activeBadge);
        }
        const priorityBadge = document.createElement('span');
        priorityBadge.className = 'zone-priority';
        priorityBadge.textContent = `PRIORITÀ ${Number(zone.priority) || 0}`;
        badges.appendChild(priorityBadge);

        top.append(icon, badges);

        const body = document.createElement('div');
        const title = document.createElement('strong');
        title.textContent = zone.name || 'Zona';
        const meta = document.createElement('p');
        meta.className = 'zone-meta-line';
        const cx = zone.center && zone.center.x !== undefined ? Math.round(zone.center.x) : 0;
        const cy = zone.center && zone.center.y !== undefined ? Math.round(zone.center.y) : 0;
        meta.textContent = `Centro (${cx}, ${cy}) · Raggio ${Math.round(zone.radius || 0)} m`;
        body.append(title, meta);

        const overridesWrap = document.createElement('div');
        overridesWrap.className = 'zone-overrides-list';
        const entries = Object.entries(zone.settings || {});
        if (entries.length === 0) {
            const inherit = document.createElement('span');
            inherit.className = 'zone-inherit-note';
            inherit.textContent = 'Eredita configurazione globale';
            overridesWrap.appendChild(inherit);
        } else {
            for (const [key, value] of entries) {
                const chip = document.createElement('span');
                chip.className = 'zone-override-chip';
                chip.textContent = `${settingLabels[key] || key}: ${formatSettingValue(key, value)}`;
                overridesWrap.appendChild(chip);
            }
        }

        card.append(top, body, overridesWrap);
        container.appendChild(card);
    }
}

function renderPersistence(persistence) {
    const enabled = !persistence || persistence.enabled !== false;
    const file = (persistence && persistence.file) || 'settings.json';
    const saveButton = document.getElementById('save-settings');
    const statusText = document.getElementById('persistence-status');
    saveButton.hidden = !enabled;
    statusText.textContent = enabled
        ? `Salvataggio automatico attivo su ${file}`
        : 'Persistenza disattivata: modifiche runtime solo in memoria';
}

function renderRuntime(data) {
    if (!data) return;
    const globalSettings = data.settings || {};
    const effective = data.effective || globalSettings;
    zonesEnabled = data.zonesEnabled !== false;
    resourceZones = data.zones || resourceZones;
    renderPersistence(data.persistence);
    renderSettings(globalSettings);
    renderModules(effective);
    setZone(data.zone, effective);
}

function closeDashboard() {
    app.classList.remove('visible');
    app.setAttribute('aria-hidden', 'true');
    post('close');
}

function showSection(section) {
    for (const item of document.querySelectorAll('.nav-item')) {
        item.classList.toggle('active', item.dataset.section === section);
    }
    for (const page of document.querySelectorAll('.page-section')) {
        page.classList.toggle('active', page.id === `section-${section}`);
    }
    document.getElementById('page-title').textContent = titles[section] || titles.overview;
}

document.querySelectorAll('.nav-item').forEach(item => {
    item.addEventListener('click', () => showSection(item.dataset.section));
});

document.querySelectorAll('[data-go]').forEach(button => {
    button.addEventListener('click', () => showSection(button.dataset.go));
});

document.getElementById('close').addEventListener('click', closeDashboard);

document.getElementById('save-settings').addEventListener('click', () => {
    post('saveSettings');
});

document.getElementById('reset-settings').addEventListener('click', () => {
    post('resetSettings');
    showToast('Configurazione ripristinata ai valori di default.', 'success');
});

document.getElementById('cleanup-now').addEventListener('click', () => {
    post('cleanupNow');
});

for (const chip of document.querySelectorAll('[data-preset]')) {
    chip.addEventListener('click', () => {
        const presetKey = chip.dataset.preset;
        const preset = presets[presetKey];
        if (!preset) return;
        renderSettings(preset);
        post('updateSettings', preset);
        showToast(`Preset applicato: ${chip.textContent}`, 'success');
    });
}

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
            rangeTimers.set(input, setTimeout(sendUpdate, 100));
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
        setZone(message.data, message.data && message.data.effective);
    } else if (message.action === 'close') {
        app.classList.remove('visible');
        app.setAttribute('aria-hidden', 'true');
    } else if (message.action === 'saveResult') {
        const data = message.data || {};
        if (data.saved) {
            showToast(`Impostazioni salvate in ${data.file || 'settings.json'}.`, 'success');
        } else {
            showToast('Salvataggio su JSON disabilitato o non riuscito.', 'warn');
        }
    } else if (message.action === 'cleanupResult') {
        const data = message.data || {};
        const peds = Number(data.peds || 0);
        const vehicles = Number(data.vehicles || 0);
        if (peds === 0 && vehicles === 0) {
            showToast('Nessuna entità idonea trovata nel raggio configurato.');
        } else {
            showToast(`Pulizia completata: ${peds} ped e ${vehicles} veicoli rimossi.`, 'success');
        }
    } else if (message.action === 'cleanupCooldown') {
        const remaining = (message.data && message.data.remaining) || 1;
        showToast(`Attendi ${remaining}s prima di eseguire un altro cleanup.`, 'warn');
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
        closeDashboard();
    }
});
