function getYoutubeUrlId(url) {
    let videoId = "";

    if (url.indexOf("youtube") !== -1) {
        const urlParts = url.split("?v=");
        videoId = urlParts[1].substring(0, 11);
    }

    if (url.indexOf("youtu.be") !== -1) {
        const urlParts = url.replace("//", "").split("/");
        videoId = urlParts[1].substring(0, 11);
    }

    return videoId;
}

function isReady(soundId, howler) {
    const sound = soundsById[soundId];
    if (!sound) {
        return
    }

    if (howler) {
        if (sound.loaded()) {
            sound.setLoaded(true);

            let time = 0;
            if (sound.getAudioPlayer() != null) {
                time = sound.getAudioPlayer()._duration;
            }

            sound.setVolume((sound.isDynamic() && !this.isSpatial()) ? 0 : sound.getVolume());

            window.postMessage({
                action: "maxDuration",
                id: soundId,
                time: time
            });

            window.postMessage({
                action: "onPlay",
                id: soundId
            });

            addToCache();
            updateVolumeSounds();
        }

        return;
    }

    let time = 0;
    if (sound.getYoutubePlayer() != null) {
        time = sound.getYoutubePlayer().getDuration();
    }

    if (sound.isDynamic() && !sound.isSpatial()) sound.setVolume(0);
    sound.setLoaded(true);

    window.postMessage({
        action: "maxDuration",
        id: soundId,
        time: time
    });

    window.postMessage({
        action: "onPlay",
        id: soundId
    });

    sound.isYoutubeReady(true);

    addToCache();
    updateVolumeSounds();

    if (!sound.isDynamic() || sound.isSpatial()) sound.setVolume(sound.getVolume());
}

function ended(soundId) {
    const sound = soundsById[soundId];

    if (sound && !sound.isPlaying()) {
        let time = 0;

        if (sound.getAudioPlayer() != null) {
            time = sound.getAudioPlayer()._duration;
        } else if (sound.getYoutubePlayer() != null) {
            time = sound.getYoutubePlayer().getDuration();
        }

        window.postMessage({ action: "finished", id: soundId, time: time });

        if (sound.isLoop()) {
            sound.play();
        }
    }
}