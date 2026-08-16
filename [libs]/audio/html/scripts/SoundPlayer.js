/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

class SoundPlayer {
    static yPlayer = null;
    youtubeIsReady = false;

    constructor() {
        this.url = "test";
        this.id = "";
        this.distance = 10.0;
        this.refDistance = this.distance / 3;
        this.maxVolume = 1.0;
        this.volume = this.maxVolume;
        this.rate = 1.0;
        this.coords = null;
        this.loop = false;
        this.spatial = false;
        this.divId = "myAudio_" + Math.floor(Math.random() * 9999999);
        this.isYoutube = false;
        this.load = false;
        this.isMuted_ = false;
        this.audioPlayer = null;
        this.pendingSeek = null;
    }

    isYoutubeReady(result) {
        this.youtubeIsReady = result;
    }

    getDistance() {
        return this.distance;
    }

    getRefDistance() {
        return this.refDistance
    }

    getCoords() {
        return this.coords;
    }

    getVolume() {
        return this.volume;
    }

    getUrlSound() {
        return this.url;
    }

    isDynamic() {
        return this.coords !== null && this.coords !== undefined;
    }

    getDivId() {
        return this.divId;
    }

    isLoop() {
        return this.loop;
    }

    getId() {
        return this.id;
    }

    isSpatial() {
        return this.spatial
    }

    loaded() {
        return this.load;
    }

    getAudioPlayer() {
        return this.audioPlayer;
    }

    getYoutubePlayer() {
        return this.yPlayer;
    }

    setLoaded(result) {
        this.load = result;
    }

    setId(result) {
        this.id = result;
    }

    setDistance(result) {
        this.distance = result;
    }

    setRefDistance(result) {
        this.refDistance = result;
    }

    setCoords(coords) {
        if (coords) {
            coords = [coords.x, coords.y, coords.z];
        }

        this.coords = coords;

        if (this.audioPlayer != null && this.isSpatial() && coords) {
            this.audioPlayer.pos(coords[0], coords[1], coords[2]);
        }
    }

    setSoundUrl(result) {
        this.url = result.replace(/<[^>]*>?/gm, '');
    }

    setLoop(result) {
        if (!this.isYoutube) {
            if (this.audioPlayer != null) {
                this.audioPlayer.loop(result);
            }
        }

        this.loop = result;
    }

    setMaxVolume(result) {
        this.maxVolume = result;
        this.setVolume((this.isDynamic() && !this.isSpatial()) ? this.volume : result);
    }

    setVolume(result) {
        this.volume = result
        if (this.volume > this.maxVolume) this.volume = this.maxVolume;

        if (this.isDynamic() && (this.isMuted_ || isMutedAll)) {
            if (!this.isYoutube) {
                if (this.audioPlayer != null) {
                    this.audioPlayer.volume(0);
                }
            } else {
                if (this.yPlayer && this.youtubeIsReady) {
                    this.yPlayer.setVolume(0);
                }
            }
        } else {
            if (!this.isYoutube) {
                if (this.audioPlayer != null) {
                    this.audioPlayer.volume(this.volume);
                }
            } else {
                if (this.yPlayer && this.youtubeIsReady) {
                    this.yPlayer.setVolume(this.volume * 100);
                }
            }
        }
    }

    setRate(result) {
        this.rate = result;

        if (!this.isYoutube) {
            if (this.audioPlayer != null) {
                this.audioPlayer.rate(result);
            }
        } else {
            if (this.yPlayer && this.youtubeIsReady) {
                this.yPlayer.setPlaybackRate(result);
            }
        }
    }

    setSpatial(state) {
        this.spatial = state;
    }

    applyPendingSeekIfAny() {
        if (this.isYoutube || !this.audioPlayer || !this.pendingSeek) {
            return;
        }

        this.audioPlayer.seek(this.pendingSeek);
        this.pendingSeek = null;
    }

    create(timeElapsed = 0) {
        window.postMessage( {
            action: "onLoading",
            id: this.getId()
        });

        const id = this.getId();
        const link = getYoutubeUrlId(this.getUrlSound());

        if (link === "") {
            this.isYoutube = false;

            this.pendingSeek = timeElapsed;

            this.audioPlayer = new Howl({
                src: [this.getUrlSound()],
                loop: this.loop,
                html5: false,
                autoplay: false,
                spatial: this.isSpatial(),
                volume: 0.0,
                format: ['mp3'],
                onend: function (event) {
                    ended(id);
                },
                onplay: () => {
                    isReady(id, true);
                    this.applyPendingSeekIfAny();
                },
            });

            if (this.isSpatial()) {
                this.audioPlayer.pannerAttr({
                    panningModel: 'HRTF',
                    distanceModel: 'linear',
                    refDistance: this.getRefDistance(),
                    maxDistance: this.getDistance(),
                    rolloffFactor: 1.0,
                    coneInnerAngle: 360,
                    coneOuterAngle: 0,
                    coneOuterGain: 0
                });

                if (this.coords) {
                    this.audioPlayer.pos(this.coords[0], this.coords[1], this.coords[2]);
                }
            }

            $("#" + this.divId).remove();
            $("body").append("<div id = '" + this.divId + "' style='display:none'>" + this.getUrlSound() + "</div>")
        } else {
            this.isYoutube = true;
            this.isYoutubeReady(false);

            $("#" + this.divId).remove();
            $("body").append("<div id='" + this.divId + "'></div>");

            this.yPlayer = new YT.Player(this.divId, {
                startSeconds: Number,

                videoId: link,
                origin: window.location.href,
                enablejsapi: 1,
                width: "0",
                height: "0",
                playerVars: {
                    controls: 0,
                },
                events: {
                    'onReady': function (event) {
                        event.target.unMute();
                        event.target.setVolume(0);
                        event.target.seekTo(timeElapsed);
                        event.target.playVideo();
                        isReady(id, false);
                    },
                    'onStateChange': function (event) {
                        if (event.data == YT.PlayerState.ENDED) {
                            ended(id);
                        }
                    }
                }
            });
        }
    }

    destroyYoutubeApi() {
        if (this.yPlayer) {
            if (typeof this.yPlayer.stopVideo === "function" && typeof this.yPlayer.destroy === "function") {
                this.yPlayer.stopVideo();
                this.yPlayer.destroy();
                this.youtubeIsReady = false;
                this.yPlayer = null;
            }
        }
    }

    delete() {
        if (this.audioPlayer != null) {
            this.audioPlayer.pause();
            this.audioPlayer.stop();
            this.audioPlayer.unload();
        }

        this.audioPlayer = null;
        $("#" + this.divId).remove();
    }

    updateVolume(distance, maxDistance) {
        let distanceRatio = (distance / maxDistance);

        if (distanceRatio < 1.0) {
            const farAway = 1 - distanceRatio;
            const vol = this.maxVolume * farAway;
            this.setVolume(vol);
            this.isMuted_ = false;
        } else {
            this.setVolume(0);
            this.isMuted_ = true;
        }
    }

    play() {
        if (!this.isYoutube) {
            if (this.audioPlayer != null) {
                if (Howler.ctx?.state === 'suspended') Howler.ctx.resume();

                this.audioPlayer.play();

                this.applyPendingSeekIfAny();
            }
        } else {
            if (this.youtubeIsReady) {
                this.yPlayer.playVideo();
            }
        }
    }

    pause() {
        if (!this.isYoutube) {
            if (this.audioPlayer != null) this.audioPlayer.pause();
        } else {
            if (this.youtubeIsReady) this.yPlayer.pauseVideo();
        }
    }

    resume() {
        if (!this.isYoutube) {
            if (this.audioPlayer != null) this.audioPlayer.play();
        } else {
            if (this.youtubeIsReady) this.yPlayer.playVideo();
        }
    }

    isMuted() {
        return this.isMuted_;
    }

    mute() {
        this.isMuted_ = true;
        this.setVolume(0)
    }

    unmute() {
        this.isMuted_ = false;
        this.setVolume(this.getVolume())
    }

    unmuteSilent() {
        this.isMuted_ = false;
    }

    setTimeElapsed(timeElapsed) {
        if (!this.isYoutube) {
            if (this.audioPlayer) {
                this.audioPlayer.seek(timeElapsed);
            } else {
                this.pendingSeek = timeElapsed;
            }
        } else {
            this.yPlayer.seekTo(timeElapsed);
        }
    }

    isPlaying() {
        if (this.isYoutube) {
            return this.youtubeIsReady && this.yPlayer.getPlayerState() == 1;
        } else {
            return this.audioPlayer != null && this.audioPlayer.playing();
        }
    }
}
