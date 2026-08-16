/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

const soundsById = {};
let closeToPlayer = [];
let isMutedAll = false;

const MAX_SPATIAL_SOUNDS = 32;
const MAX_NONSPATIAL_SOUNDS = 16;

let spatialCount = 0;
let nonSpatialCount = 0;

let playerCoords = [-90000, -90000, -90000];

function degToRad(deg) {
    return deg * (Math.PI / 180);
}

function computeOrientation(rot) {
    const pitch = degToRad(rot.x);
    const yaw = degToRad(rot.z);

    const fx = -Math.sin(yaw) * Math.cos(pitch);
    const fy = Math.cos(yaw) * Math.cos(pitch);
    const fz = Math.sin(pitch);
    const forward = { x: fx, y: fy, z: fz };

    let up = { x: 0.0, y: 0.0, z: 1.0 };

    const rx = forward.y * up.z - forward.z * up.y;
    const ry = forward.z * up.x - forward.x * up.z;
    const rz = forward.x * up.y - forward.y * up.x;
    const right = { x: rx, y: ry, z: rz };

    up = {
        x: right.y * forward.z - right.z * forward.y,
        y: right.z * forward.x - right.x * forward.z,
        z: right.x * forward.y - right.y * forward.x
    };

    return { forward, up };
}

$(function() {
	window.addEventListener('message', function(event) {
        const item = event.data;

        switch (item.action) {
            case "info": {
                if (item.coords) {
                    playerCoords = [item.coords.x, item.coords.y, item.coords.z];
                    Howler.pos(playerCoords[0], playerCoords[1], playerCoords[2]);
                }

                if (item.rotation) {
                    const orientation = computeOrientation(item.rotation);
                    const forward = orientation.forward;
                    const up = orientation.up;
                    Howler.orientation(forward.x, forward.y, forward.z, up.x, up.y, up.z);
                }
                
                if (item.refreshDelayMs) {
                    setInterval(updateVolumeSounds, item.refreshDelayMs);
                }

                break;
            }

            case "volume": {
                const sound = soundsById[item.id];

                if (sound != null && !sound.isSpatial()) { // doesnt apply if sound is spatial cause its auto managed
                    sound.setMaxVolume(item.volume);
                }

                break;
            }

            case "rate": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.setRate(item.rate);
                }

                break;
            }

            case "timeElapsed": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.setTimeElapsed(item.timeElapsed);
                }

                break;
            }

            case "play": {
                deleteSound(item.id);
                evictOldestIfAtLimit(item.spatial === true);

                const sd = new SoundPlayer();
                sd.setId(item.id);
                sd.setSoundUrl(item.url);
                sd.setCoords(item.coords);
                sd.setLoop(item.loop);
                sd.setRefDistance(item.refDistance);
                sd.setDistance(item.distance);
                sd.setSpatial(item.spatial);
                sd.create(item.timeElapsed);
                sd.setMaxVolume(item.volume);
                sd.setRate(item.rate);
                sd.play();
                registerSound(item.id, sd);

                break;
            }

            case "distance": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.setDistance(item.distance);
                }

                break;
            }

            case "coords": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.setCoords(item.coords);
                }

                break;
            }

            case "resume": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.resume();
                }

                break;
            }

            case "pause": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.pause();
                }

                break;
            }

            case "delete": {
                deleteSound(item.id);
                break;
            }

            case "repeat": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.setTimeElapsed(0);
                    sound.play();
                }

                break;
            }

            case "url": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.destroyYoutubeApi();
                    sound.delete();
                    sound.setSoundUrl(item.url);
                    sound.setLoaded(false);
                    sound.create();

                    sound.play();
                }

                break;
            }

            case "loop": {
                const sound = soundsById[item.id];

                if (sound != null) {
                    sound.setLoop(item.loop);
                }

                break;
            }

            case "unmuteAll": {
                isMutedAll = false;

                for (let soundId in soundsById) {
                    const sound = soundsById[soundId];
                    if (sound.isDynamic()) {
                        sound.unmuteSilent();
                    }
                }

                updateVolumeSounds();
                break;
            }

            case "muteAll": {
                isMutedAll = true;

                for (let soundId in soundsById) {
                    const sound = soundsById[soundId];
                    if (sound.isDynamic()) {
                        sound.mute();
                    }
                }

                break;
            }
		}
    })
});  	

function getDistance(loc1, loc2) {
	const deltaX = loc1[0] - loc2[0];
    const deltaY = loc1[1] - loc2[1];
    const deltaZ = loc1[2] - loc2[2];

    const distance = Math.sqrt(deltaX * deltaX + deltaY * deltaY + deltaZ * deltaZ);
	return distance;
}

function registerSound(soundId, sound) {
    soundsById[soundId] = sound;
    if (sound.isSpatial()) spatialCount++;
    else nonSpatialCount++;
}

function deleteSound(soundId) {
    const sound = soundsById[soundId];
    if (sound == null) return;

    if (sound.isSpatial()) spatialCount--;
    else nonSpatialCount--;

    sound.destroyYoutubeApi();
    sound.delete();
    delete soundsById[soundId];
}

function evictOldestIfAtLimit(isSpatial) {
    const count = isSpatial ? spatialCount : nonSpatialCount;
    const limit = isSpatial ? MAX_SPATIAL_SOUNDS : MAX_NONSPATIAL_SOUNDS;

    if (count < limit) return;

    for (let soundId in soundsById) {
        if (soundsById[soundId].isSpatial() === isSpatial) {
            deleteSound(soundId);
            return;
        }
    }
}

function addToCache() {
    closeToPlayer = [];

    if (!isMutedAll) {
        for (let soundId in soundsById) {
            const sound = soundsById[soundId];

            if (sound.isDynamic()) {
                const distance = getDistance(playerCoords, sound.getCoords());
                const distanceMax = sound.getDistance();

                if (distance < distanceMax + 30) {
                    closeToPlayer[soundId] = soundId;
                } else {
                    if (sound.loaded()) {
                        sound.mute();
                    }
                }
            }
        }
	}
}

setInterval(addToCache, 1000);
setInterval(resumeAudioContextIfNeeded, 1000);

function resumeAudioContextIfNeeded() {
    if (Howler.ctx && Howler.ctx.state === 'suspended') {
        Howler.ctx.resume();
    }
}

function updateVolumeSounds() {
    if (!isMutedAll) {
        for (let soundId in closeToPlayer) {
            const sound = soundsById[soundId];

            if (sound != null) {
                if (sound.isDynamic() && !sound.isSpatial()) {
                    const distance = getDistance(playerCoords, sound.getCoords());
                    const maxDistance = sound.getDistance();

                    if (distance < maxDistance) {
                        sound.updateVolume(distance, maxDistance);
                        continue;
                    }

                    sound.mute();
                }
            }
        }
    }
}