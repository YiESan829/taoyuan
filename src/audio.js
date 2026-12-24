(function (root) {
  'use strict';

  // Traditional Chinese Pentatonic scale (宫商角徵羽: C D E G A)
  const PENTATONIC = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66];

  function createAudio() {
    let ctx = null;
    let muted = false;

    function ensureCtx() {
      if (muted) return null;
      if (!ctx) {
        const AudioCtx = root.AudioContext || root.webkitAudioContext;
        if (!AudioCtx) return null;
        try {
          ctx = new AudioCtx();
        } catch (e) {
          return null;
        }
      }
      if (ctx.state === 'suspended') {
        ctx.resume().catch(function () {});
      }
      return ctx;
    }

    function playPluck(freq, duration, volume, delay, type) {
      const c = ensureCtx();
      if (!c) return;
      const now = c.currentTime + (delay || 0);
      const osc = c.createOscillator();
      const gain = c.createGain();
      osc.type = type || 'triangle';
      osc.frequency.setValueAtTime(freq, now);
      osc.frequency.exponentialRampToValueAtTime(freq * 1.003, now + duration);

      gain.gain.setValueAtTime(0.0001, now);
      gain.gain.linearRampToValueAtTime(volume || 0.08, now + 0.015);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + duration);

      osc.connect(gain);
      gain.connect(c.destination);
      osc.start(now);
      osc.stop(now + duration + 0.02);
    }

    return {
      isMuted: function () { return muted; },
      toggleMute: function () {
        muted = !muted;
        return muted;
      },
      playPlant: function () {
        playPluck(392.0, 0.12, 0.06, 0, 'sine');
        playPluck(523.25, 0.14, 0.05, 0.04, 'triangle');
      },
      playWater: function () {
        playPluck(659.25, 0.14, 0.05, 0, 'sine');
        playPluck(783.99, 0.16, 0.05, 0.05, 'sine');
        playPluck(1046.5, 0.18, 0.04, 0.1, 'sine');
      },
      playHarvest: function () {
        const idx = Math.floor(Math.random() * 4);
        playPluck(PENTATONIC[idx], 0.22, 0.075, 0, 'triangle');
        playPluck(PENTATONIC[idx + 2], 0.26, 0.06, 0.06, 'sine');
      },
      playCoin: function () {
        playPluck(880.0, 0.16, 0.07, 0, 'triangle');
        playPluck(1174.66, 0.26, 0.065, 0.07, 'triangle');
      },
      playCook: function () {
        playPluck(523.25, 0.16, 0.06, 0, 'triangle');
        playPluck(659.25, 0.18, 0.06, 0.06, 'triangle');
        playPluck(783.99, 0.25, 0.07, 0.12, 'triangle');
      },
      playRadish: function () {
        playPluck(783.99, 0.11, 0.065, 0, 'sine');
        playPluck(1046.5, 0.16, 0.06, 0.06, 'sine');
      },
      playLevelUp: function () {
        [523.25, 659.25, 783.99, 880.0, 1046.5].forEach(function (f, i) {
          playPluck(f, 0.35, 0.075, i * 0.08, 'triangle');
        });
      },
      playClick: function () {
        playPluck(587.33, 0.07, 0.035, 0, 'sine');
      }
    };
  }

  root.TaoyuanAudio = createAudio;
})(typeof globalThis !== 'undefined' ? globalThis : window);
