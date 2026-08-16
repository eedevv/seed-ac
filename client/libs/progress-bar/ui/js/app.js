/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

const { createApp } = Vue;

createApp({
    data() {
        return {
            progressBar: null,
            progressInterval: null
        }
    },
    methods: {
        messageListener(event) {
            const data = event.data;

            if (data.action === 'showProgressBar') {
                this.progressBar = { text: data.text, duration: data.duration, currentProgress: 0 };

                this.progressInterval = setInterval(() => {
                    this.addProgress(1);
                }, this.progressBar.duration / 100);
            } else if (data.action === 'clearProgressBar') {
                if (!this.progressBar || this.progressBar.text !== data.text) return;

                this.clearProgressBar();
            } else if (data.action === 'addProgress') {
                if (!this.progressBar || this.progressBar.text !== data.text) return;

                this.addProgress(data.progress);
            }
        },
        clearProgressBar() {
            if (this.progressInterval) {
                clearInterval(this.progressInterval);
                this.progressInterval = null;
            }

            if (this.progressBar) {
                this.progressBar = null;
            }
        },
        addProgress(progress) {
            if ((this.progressBar.currentProgress + progress) >= 100) {
                this.progressBar.currentProgress = 100;
                this.clearProgressBar();
                window.postMessage({ action: 'done' });

                return;
            }

            this.progressBar.currentProgress += progress;
        }
    },
    mounted() {
        window.addEventListener('message', this.messageListener);
    },
    beforeUnmount() {
        window.removeEventListener('message', this.messageListener);
    },
}).mount('#app');