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
            inputBox: null,
            notificationText: null,
            wasEnterDown: false,
        }
    },
    methods: {
        messageListener(event) {
            const data = event.data;

            if (data.action === 'showInputBox') {
                let text = data.params.text || '';
                if (typeof text === 'number') {
                    text = text.toString();
                }

                this.inputBox = {
                    title: data.title,
                    type: data.params.type || 'text',
                    placeholder: data.params.placeholder || '',
                    minCharacters: data.params.minCharacters,
                    maxCharacters: data.params.maxCharacters,
                    text: text
                }

                // Autofocus the input
                setTimeout(() => {
                    const inputBox = document.getElementById('inputBox');
                    inputBox.focus();
                }, 0);
            } else if (data.action === 'clearInputBox') {
                this.inputBox = null;
            }
        },
        keyDown(event) {
            if (event.key === 'Enter') {
                this.wasEnterDown = true;
            }
        },
        keyUp(event) {
            if (event.key === 'Enter' && this.wasEnterDown) {
                this.wasEnterDown = false;

                let text = this.inputBox.text;
                const minCharacters = this.inputBox.minCharacters;

                if (minCharacters && (text.toString().length < minCharacters)) {
                    this.notification(`Le nombre de caractères minimal est ${minCharacters}.`, 4);
                    return;
                }

                if (this.inputBox.type === 'number') {
                    text = Number(text);
                } else {
                    text = text.toString();
                }

                window.postMessage({ action: 'confirmed', text });
            } else if (event.key === 'Escape') {
                window.postMessage({ action: 'close' });
            }
        },
        parseInput(event) {
            const value = event.target.value;

            // Handles max characters
            // We need to do this ourselves because maxlength property is not supported by number inputs
            if (this.inputBox.maxCharacters && value.toString().length > this.inputBox.maxCharacters) {
                this.inputBox.text = value.slice(0, this.inputBox.maxCharacters);
            }
        },
        monitorInput(event) {
            if (this.inputBox.type === 'number' && event.code === 'KeyE') {
                event.preventDefault();
            }
        },
        notification(text, duration) {
            if (this.lastNotificationTimeout) {
                clearTimeout(this.lastNotificationTimeout);
            }

            this.notificationText = text;
            this.lastNotificationTimeout = setTimeout(() => { this.notificationText = null; }, duration * 1000);
        }
    },
    mounted() {
        window.addEventListener('message', this.messageListener);
        window.addEventListener('keydown', this.keyDown);
        window.addEventListener('keyup', this.keyUp);
    },
    beforeUnmount() {
        window.removeEventListener('message', this.messageListener);
        window.removeEventListener('keydown', this.keyDown);
        window.removeEventListener('keyup', this.keyUp);
    },
}).mount('#app');