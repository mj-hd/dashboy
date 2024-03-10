package io.github.mertguner.sound_generator;

import android.annotation.TargetApi;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.os.Build;

import io.github.mertguner.sound_generator.generators.sawtoothGenerator;
import io.github.mertguner.sound_generator.generators.signalDataGenerator;
import io.github.mertguner.sound_generator.generators.sinusoidalGenerator;
import io.github.mertguner.sound_generator.generators.squareWaveGenerator;
import io.github.mertguner.sound_generator.generators.triangleGenerator;
import io.github.mertguner.sound_generator.handlers.isPlayingStreamHandler;
import io.github.mertguner.sound_generator.models.WaveTypes;

@TargetApi(Build.VERSION_CODES.CUPCAKE)
public class SoundGenerator {

    private Thread bufferThread;
    private AudioTrack audioTrack;
    private signalDataGenerator generator1;
    private signalDataGenerator generator2;
    private boolean isPlaying = false;
    private int minSamplesSize;
    private WaveTypes waveType = WaveTypes.SINUSOIDAL;
    private float rightVolume = 1, leftVolume = 1;

    public void setAutoUpdateOneCycleSample(boolean autoUpdateOneCycleSample) {
        if (generator1 != null && generator2 != null) {
            generator1.setAutoUpdateOneCycleSample(autoUpdateOneCycleSample);
            generator2.setAutoUpdateOneCycleSample(autoUpdateOneCycleSample);
        }
    }

    public int getSampleRate() {
        if (generator1 != null)
            return generator1.getSampleRate();
        return 0;
    }

    public void setSampleRate(int sampleRate) {
        if (generator1 != null && generator2 != null) {
            generator1.setSampleRate(sampleRate);
            generator2.setSampleRate(sampleRate);
        }
    }

    public void refreshOneCycleData() {
        if (generator1 != null && generator2 != null) {
            generator1.createOneCycleData(true);
            generator2.createOneCycleData(true);
        }
    }

    public void setFrequency(int index, float v) {
      if (index == 1) {
        if (generator1 != null)
            generator1.setFrequency(v);
      } else {
        if (generator2 != null)
            generator2.setFrequency(v);
      }
    }

    public float getFrequency() {
        if (generator1 != null)
            return generator1.getFrequency();
        return 0;
    }

    public void setBalance(float balance) {
        balance = Math.max(-1, Math.min(1, balance));

        rightVolume = (balance >= 0) ? 1 : (balance == -1) ? 0 : (1 + balance);
        leftVolume = (balance <= 0) ? 1 : (balance == 1) ? 0 : (1 - balance);
        if (audioTrack != null) {
            audioTrack.setStereoVolume(leftVolume, rightVolume);
        }
    }

    public void setVolume(int index, float volume) {
        volume = Math.max(0, Math.min(1, volume));

        if (index == 1) {
          leftVolume = volume;
        } else {
          rightVolume = volume;
        }
    }

    public void setWaveform(WaveTypes waveType) {
        if (this.waveType.equals(waveType) || (generator1 == null) || (generator2 == null))
            return;

        this.waveType = waveType;

        if (waveType.equals(WaveTypes.SINUSOIDAL)) {
            generator1.setGenerator(new sinusoidalGenerator());
            generator2.setGenerator(new sinusoidalGenerator());
        }
        else if (waveType.equals(WaveTypes.TRIANGLE)) {
            generator1.setGenerator(new triangleGenerator());
            generator2.setGenerator(new triangleGenerator());
        }
        else if (waveType.equals(WaveTypes.SQUAREWAVE)) {
            generator1.setGenerator(new squareWaveGenerator());
            generator2.setGenerator(new squareWaveGenerator());
        }
        else if (waveType.equals(WaveTypes.SAWTOOTH)) {
            generator1.setGenerator(new sawtoothGenerator());
            generator2.setGenerator(new sawtoothGenerator());
        }
    }

    public boolean init(int sampleRate) {
        try {
            minSamplesSize = AudioTrack.getMinBufferSize(
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_STEREO,
                    AudioFormat.ENCODING_PCM_16BIT);

            generator1 = new signalDataGenerator(minSamplesSize / 2, sampleRate);
            generator2 = new signalDataGenerator(minSamplesSize / 2, sampleRate);

            audioTrack = new AudioTrack(
                    AudioManager.STREAM_MUSIC,
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_STEREO,
                    AudioFormat.ENCODING_PCM_16BIT,
                    minSamplesSize,
                    AudioTrack.MODE_STREAM);

            return true;
        }catch (Exception ex)
        {
            return false;
        }
    }

    public boolean isPlaying() {
        return isPlaying;
    }

    public void startPlayback() {
        if (bufferThread != null || audioTrack == null) return;

        isPlaying = true;

        bufferThread = new Thread(new Runnable() {
            @Override
            public void run() {
                audioTrack.flush();
                audioTrack.setPlaybackHeadPosition(0);
                audioTrack.play();
                while (isPlaying) {
                    short[] left = generator1.getData();
                    short[] right = generator2.getData();
                    short[] interleaved = new short[left.length + right.length];
                    for (int i = 0; i < left.length + right.length; i+=2) {
                      interleaved[i] = (short)((float)left[i / 2] * leftVolume);
                      interleaved[i + 1] = (short)((float)right[i / 2] * rightVolume);
                    }
                    audioTrack.write(interleaved, 0, minSamplesSize);
                }
            }
        }
        );

        isPlayingStreamHandler.change(true);

        bufferThread.start();
    }

    public void stopPlayback() {
        if (bufferThread == null) return;

        isPlaying = false;

        try {
            bufferThread.join(); //Waiting thread
        } catch (InterruptedException e) {
            e.printStackTrace();
        }

        isPlayingStreamHandler.change(false);
        bufferThread = null;

        if (audioTrack != null) {
            audioTrack.stop();
        }
    }

    public void release() {
        if (isPlaying())
            stopPlayback();
        audioTrack.release();
    }

}
