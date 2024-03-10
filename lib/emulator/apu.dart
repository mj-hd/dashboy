import 'dart:math';

import 'package:dashboy/emulator/utils.dart';
import 'package:sound_generator/sound_generator.dart';
import 'package:sound_generator/waveTypes.dart';

class _Sweep extends BitFieldU8 {
  _Sweep() : super({});

  _Sweep.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get numberOfSweepShift => valueRange(0, 3);
  Bit get increaseDecrease => value(3);
  List<Bit> get sweepTime => valueRange(4, 3);
}

class _LengthWavePattern extends BitFieldU8 {
  _LengthWavePattern() : super({});

  _LengthWavePattern.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get soundLengthData => valueRange(0, 6);
  List<Bit> get wavePatternDuty => valueRange(6, 2);
}

class _VolumeEnvelope extends BitFieldU8 {
  _VolumeEnvelope() : super({});
  _VolumeEnvelope.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get numberOfEnvelopeSweep => valueRange(0, 3);
  Bit get envelopeDirection => value(3);
  List<Bit> get initialVolumeOfEnvelope => valueRange(4, 3);
}

class _FrequencyLow extends BitFieldU8 {
  _FrequencyLow() : super({});
  _FrequencyLow.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get frequencyLow => valueRange(0, 8);
}

class _FrequencyHigh extends BitFieldU8 {
  _FrequencyHigh() : super({});
  _FrequencyHigh.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get frequencyHigh => valueRange(0, 3);
  Bit get counterConsecutiveSelection => value(6);
  Bit get initial => value(7);
}

class _Channel3SoundOnOff extends BitFieldU8 {
  _Channel3SoundOnOff() : super({});
  _Channel3SoundOnOff.fromU8(int u8) : super.fromU8(u8);

  Bit get off => value(7);
}

class _SoundLength extends BitFieldU8 {
  _SoundLength() : super({});
  _SoundLength.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get length => valueRange(0, 8);
}

class _SelectOutputLevel extends BitFieldU8 {
  _SelectOutputLevel() : super({});
  _SelectOutputLevel.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get selectOutputLevel => valueRange(5, 2);
}

class _NoiseLength extends BitFieldU8 {
  _NoiseLength() : super({});
  _NoiseLength.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get length => valueRange(0, 6);
}

class _PolynomialCounter extends BitFieldU8 {
  _PolynomialCounter() : super({});
  _PolynomialCounter.fromU8(int u8) : super.fromU8(u8);

  List<Bit> get shiftClockFrequency => valueRange(4, 4);
  Bit get counterStepWidth => value(3);
  List<Bit> get dividingRatioOfFrequency => valueRange(0, 3);
}

class _ChannelControl extends BitFieldU8 {
  _ChannelControl() : super({});
  _ChannelControl.fromU8(int u8) : super.fromU8(u8);

  Bit get outputVinToSO2Terminal => value(7);
  List<Bit> get so2OutputLevel => valueRange(4, 3);
  Bit get outputVinToSo1Terminal => value(3);
  List<Bit> get so1OutputLevel => valueRange(0, 3);
}

class _SelectionOfSoundOutputTerminal extends BitFieldU8 {
  _SelectionOfSoundOutputTerminal() : super({});
  _SelectionOfSoundOutputTerminal.fromU8(int u8) : super.fromU8(u8);

  Bit get outputSound4ToSo2Terminal => value(7);
  Bit get outputSound3ToSo2Terminal => value(6);
  Bit get outputSound2ToSo2Terminal => value(5);
  Bit get outputSound1ToSo2Terminal => value(4);
  Bit get outputSound4ToSo1Terminal => value(3);
  Bit get outputSound3ToSo1Terminal => value(2);
  Bit get outputSound2ToSo1Terminal => value(1);
  Bit get outputSound1ToSo1Terminal => value(0);
}

class _SoundOnOff extends BitFieldU8 {
  _SoundOnOff() : super({});
  _SoundOnOff.fromU8(int u8) : super.fromU8(u8);

  Bit get allOnOff => value(7);
  Bit get sound4On => value(3);
  Bit get sound3On => value(2);
  Bit get sound2On => value(1);
  Bit get sound1On => value(0);
}

class _Channel {
  _Channel(this.index) {
    SoundGenerator.play();
  }

  int index;

  final sweep = _Sweep();
  final soundLengthWavePattern = _LengthWavePattern();
  final volumeEnvelope = _VolumeEnvelope();
  final frequencyLow = _FrequencyLow();
  final frequencyHigh = _FrequencyHigh();

  bool playing = false;
  bool enabled = true;
  bool played = false;
  int freq = 0;
  int freqSweeps = 0;
  int length = 0;
  int leftMasterVolume = 0;
  int rightMasterVolume = 0;
  int volume = 0;
  int volumeSweeps = 0;

  void setEnabled(bool val) {
    enabled = val;

    if (enabled && !played) {
      SoundGenerator.play();
      played = true;
      playing = true;
    }
  }

  void _applyPlaying() {
    if (playing && !played) {
      _applyVolume();
      played = true;
    }
    if (!playing && played) {
      print("stop");
      SoundGenerator.setVolume(index, 0);
      played = false;
    }
  }

  void _applyFreq() {
    if (freq != 2047) {
      final f = 131072.0 / (2048 - freq);
      print(f);
      SoundGenerator.setFrequency(index, f.clamp(0, 10000));
      if (playing && !played) {
        _applyVolume();
      }
    } else {
      SoundGenerator.setVolume(index, 0);
      played = false;
    }
  }

  void updateFreq() {
    freq = frequencyLow.toU8() | (frequencyHigh.frequencyHigh.get() << 8);

    _applyFreq();

    if (frequencyHigh.initial.val) {
      if (length == 0) {
        length = 64 - soundLengthWavePattern.soundLengthData.get();
        enabled = true;
        playing = true;
        _applyPlaying();
      }
    }
  }

  void updateSweep() {
    freqSweeps = sweep.numberOfSweepShift.get();
  }

  void tickSweep() {
    if (freqSweeps > 0) {
      freqSweeps -= 1;

      int n = freq * pow(2, sweep.sweepTime.get()).toInt();

      if (sweep.increaseDecrease.val) {
        n *= -1;
      }

      freq += n;

      _applyFreq();
    }
  }

  void updateLength() {
    length = 64 - soundLengthWavePattern.soundLengthData.get();

    playing = true;
    _applyPlaying();
  }

  void tickLength() {
    if (frequencyHigh.counterConsecutiveSelection.val) {
      if (length > 0) {
        length -= 1;

        if (length == 0) {
          playing = false;
          _applyPlaying();
        }
      }
    }
  }

  void _applyVolume() {
    print("setvolume" + volume.toString());
    if (index == 1) {
      SoundGenerator.setVolume(
          index, (leftMasterVolume * volume).toDouble() / 256.0 / 2.0);
    } else {
      SoundGenerator.setVolume(
          index, (rightMasterVolume * volume).toDouble() / 256.0 / 2.0);
    }
  }

  void updateVolume() {
    volume = volumeEnvelope.initialVolumeOfEnvelope.get();
    volumeSweeps = volumeEnvelope.numberOfEnvelopeSweep.get();

    _applyVolume();
  }

  void tickVolume() {
    if (volumeSweeps > 0) {
      volumeSweeps -= 1;

      int delta = 0;

      if (volumeEnvelope.envelopeDirection.val) {
        delta = 1;
      } else {
        delta = -1;
      }

      volume += delta;

      _applyVolume();
    }
  }

  void setLeftMasterVolume(int volume) {
    leftMasterVolume = volume;
    _applyVolume();
  }

  void setRightMasterVolume(int volume) {
    rightMasterVolume = volume;
    _applyVolume();
  }
}

class Apu {
  int _cycles = 0;
  int _sequences = 0;

  final _channel3SoundOnOff = _Channel3SoundOnOff();
  final _channel3SoundLength = _SoundLength();
  final _channel3SelectOutputLevel = _SelectOutputLevel();
  final _channel3FrequencyLow = _FrequencyLow();
  final _channel3FrequencyHigh = _FrequencyHigh();
  final _channel4SoundLength = _SoundLength();
  final _channel4VolumeEnvelope = _VolumeEnvelope();
  final _channel4PolynomialCounter = _PolynomialCounter();
  final _channel4CounterConsecutive = _FrequencyHigh();
  final _channelControl = _ChannelControl();
  final _selectionOfSoundOutputTerminal = _SelectionOfSoundOutputTerminal();
  final _soundOnOff = _SoundOnOff();
  final _ram = List.filled(0x10, 0);

  final _channel1 = _Channel(1);
  final _channel2 = _Channel(2); // TODO: SoundGeneratorは1channelしか対応してない…

  void tick() {
    _cycles += 1;

    if (_cycles % 8192 == 0) {
      _cycles = 0;
      _sequences += 1;

      if (_sequences % 2 == 0) {
        _channel1.tickLength();
        _channel2.tickLength();
      }

      if (_sequences % 4 == 0) {
        _channel1.tickSweep();
        _channel2.tickSweep();
      }

      if (_sequences % 8 == 0) {
        _channel1.tickVolume();
        _channel2.tickVolume();
        _sequences = 0;
      }
    }
  }

  int readChannel1Sweep() {
    return _channel1.sweep.toU8();
  }

  int readChannel1SoundLengthWavePattern() {
    return _channel1.soundLengthWavePattern.toU8();
  }

  int readChannel1VolumeEnvelope() {
    return _channel1.volumeEnvelope.toU8();
  }

  int readChannel1FrequencyLow() {
    return _channel1.frequencyLow.toU8();
  }

  int readChannel1FrequencyHigh() {
    return _channel1.frequencyHigh.toU8();
  }

  int readChannel2SoundLengthWavePattern() {
    return _channel2.soundLengthWavePattern.toU8();
  }

  int readChannel2VolumeEnvelope() {
    return _channel2.volumeEnvelope.toU8();
  }

  int readChannel2FrequencyLow() {
    return _channel2.frequencyLow.toU8();
  }

  int readChannel2FrequencyHigh() {
    return _channel2.frequencyHigh.toU8();
  }

  int readChannel3SoundOnOff() {
    return _channel3SoundOnOff.toU8();
  }

  int readChannel3SoundLength() {
    return _channel3SoundLength.toU8();
  }

  int readChannel3SelectOutputLevel() {
    return _channel3SelectOutputLevel.toU8();
  }

  int readChannel3FrequencyLow() {
    return _channel3FrequencyLow.toU8();
  }

  int readChannel3FrequencyHigh() {
    return _channel3FrequencyHigh.toU8();
  }

  int readChannel4SoundLength() {
    return _channel4SoundLength.toU8();
  }

  int readChannel4VolumeEnvelope() {
    return _channel4VolumeEnvelope.toU8();
  }

  int readChannel4PolynomialCounter() {
    return _channel4PolynomialCounter.toU8();
  }

  int readChannel4CounterConsecutive() {
    return _channel4CounterConsecutive.toU8();
  }

  int readChannelControl() {
    return _channelControl.toU8();
  }

  int readSelectionOfSoundOutputTerminal() {
    return _selectionOfSoundOutputTerminal.toU8();
  }

  int readSoundOnOff() {
    return _soundOnOff.toU8();
  }

  int readWavePattern(int addr) {
    return _ram[addr - 0xFF30];
  }

  void writeChannel1Sweep(int val) {
    _channel1.sweep.setU8(val);
    _channel1.updateSweep();
  }

  void writeChannel1SoundLengthWavePattern(int val) {
    _channel1.soundLengthWavePattern.setU8(val);
    _channel1.updateLength();
  }

  void writeChannel1VolumeEnvelope(int val) {
    _channel1.volumeEnvelope.setU8(val);
    _channel1.updateVolume();
  }

  void writeChannel1FrequencyLow(int val) {
    _channel1.frequencyLow.setU8(val);
    _channel1.updateFreq();
  }

  void writeChannel1FrequencyHigh(int val) {
    _channel1.frequencyHigh.setU8(val);
    _channel1.updateFreq();
  }

  void writeChannel2SoundLengthWavePattern(int val) {
    _channel2.soundLengthWavePattern.setU8(val);
    _channel2.updateSweep();
  }

  void writeChannel2VolumeEnvelope(int val) {
    _channel2.volumeEnvelope.setU8(val);
    _channel2.updateVolume();
  }

  void writeChannel2FrequencyLow(int val) {
    _channel2.frequencyLow.setU8(val);
    _channel2.updateFreq();
  }

  void writeChannel2FrequencyHigh(int val) {
    _channel2.frequencyHigh.setU8(val);
    _channel2.updateFreq();
  }

  void writeChannel3SoundOnOff(int val) {
    _channel3SoundOnOff.setU8(val);
  }

  void writeChannel3SoundLength(int val) {
    _channel3SoundLength.setU8(val);
  }

  void writeChannel3SelectOutputLevel(int val) {
    _channel3SelectOutputLevel.setU8(val);
  }

  void writeChannel3FrequencyLow(int val) {
    _channel3FrequencyLow.setU8(val);
  }

  void writeChannel3FrequencyHigh(int val) {
    _channel3FrequencyHigh.setU8(val);
  }

  void writeChannel4SoundLength(int val) {
    _channel4SoundLength.setU8(val);
  }

  void writeChannel4VolumeEnvelope(int val) {
    _channel4VolumeEnvelope.setU8(val);
  }

  void writeChannel4PolynomialCounter(int val) {
    _channel4PolynomialCounter.setU8(val);
  }

  void writeChannel4CounterConsecutive(int val) {
    _channel4CounterConsecutive.setU8(val);
  }

  void writeChannelControl(int val) {
    _channelControl.setU8(val);
    _channel1.setRightMasterVolume(_channelControl.so1OutputLevel.get());
    _channel1.setLeftMasterVolume(_channelControl.so2OutputLevel.get());
    _channel2.setRightMasterVolume(_channelControl.so1OutputLevel.get());
    _channel2.setLeftMasterVolume(_channelControl.so2OutputLevel.get());
  }

  void writeSelectionOfSoundOutputTerminal(int val) {
    _selectionOfSoundOutputTerminal.setU8(val);
    // TODO: pan
  }

  void writeSoundOnOff(int val) {
    _soundOnOff.setU8(val);
    _channel1.setEnabled(!_soundOnOff.allOnOff.val);
    _channel2.setEnabled(!_soundOnOff.allOnOff.val);
  }

  void writeWavePattern(int addr, int val) {
    _ram[addr - 0xFF30] = val;
  }
}
