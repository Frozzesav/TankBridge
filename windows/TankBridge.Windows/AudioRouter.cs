using NAudio.CoreAudioApi;
using NAudio.Wave;

namespace TankBridge;

public sealed class AudioRouter : IDisposable
{
    private readonly List<WasapiCapture> captures = [];
    private WasapiOut? output;
    private bool disposing;
    public AudioBuffer Voice { get; private set; } = null!;
    public AudioBuffer Guitar { get; private set; } = null!;
    private float outputPeak;
    public float TakeOutputPeak() => Interlocked.Exchange(ref outputPeak, 0);
    public event Action<string>? Failed;

    public AudioRouter(MMDevice voice, MMDevice guitar, MMDevice cable, int channel)
    {
        if (voice.ID == guitar.ID) throw new ArgumentException("Select two different inputs / Выбери два разных входа.");
        if (!IsCable(cable.FriendlyName)) throw new ArgumentException("Select CABLE Input as output / Выбери CABLE Input.");
        try
        {
            Voice = AddCapture(voice, 0);
            Guitar = AddCapture(guitar, channel);
            output = new WasapiOut(cable, AudioClientShareMode.Shared, true, 60);
            output.Init(new MixProvider(this));
            output.PlaybackStopped += (_, e) => { if (!disposing) Failed?.Invoke(e.Exception?.Message ?? "Audio output stopped / Выход остановлен."); };
        }
        catch { Dispose(); throw; }
    }
    public static bool IsCable(string name) => name.Contains("CABLE Input", StringComparison.OrdinalIgnoreCase);
    public static bool IsVirtualInput(string name) => name.Contains("CABLE Output", StringComparison.OrdinalIgnoreCase);
    private AudioBuffer AddCapture(MMDevice device, int selection)
    {
        var capture = new WasapiCapture(device);
        captures.Add(capture);
        var format = capture.WaveFormat;
        if (selection < 0 || selection > format.Channels) throw new ArgumentException($"{device.FriendlyName}: channel {selection} unavailable / Нет такого канала.");
        var buffer = new AudioBuffer(format.SampleRate);
        bool floating = format.Encoding == WaveFormatEncoding.IeeeFloat ||
            format is WaveFormatExtensible ext && ext.SubFormat == new Guid("00000003-0000-0010-8000-00aa00389b71");
        int bytes = format.BitsPerSample / 8;
        if ((floating && bytes != 4) || (!floating && bytes is not (2 or 3 or 4)))
            throw new NotSupportedException($"Unsupported input format / Формат не поддержан: {format}");
        float[] scratch = new float[Math.Max(8192, format.SampleRate / 2)];
        capture.DataAvailable += (_, e) =>
        {
            int frames = e.BytesRecorded / format.BlockAlign;
            for (int start = 0; start < frames; start += scratch.Length)
            {
                int count = Math.Min(scratch.Length, frames - start);
                for (int frame = 0; frame < count; frame++)
                {
                    int offset = (start + frame) * format.BlockAlign;
                    int first = selection == 0 ? 0 : selection - 1;
                    float value = Decode(e.Buffer, offset + first * bytes, bytes, floating);
                    if (selection == 0 && format.Channels > 1) value = (value + Decode(e.Buffer, offset + bytes, bytes, floating)) * .5f;
                    scratch[frame] = value;
                }
                buffer.Push(scratch.AsSpan(0, count));
            }
        };
        capture.RecordingStopped += (_, e) => { if (!disposing) Failed?.Invoke(e.Exception?.Message ?? "Audio input stopped / Вход остановлен."); };
        return buffer;
    }
    private static float Decode(byte[] data, int offset, int bytes, bool floating)
    {
        if (floating) return BitConverter.ToSingle(data, offset);
        return bytes switch
        {
            2 => BitConverter.ToInt16(data, offset) / 32768f,
            3 => ((data[offset] | data[offset + 1] << 8 | data[offset + 2] << 16) << 8 >> 8) / 8388608f,
            4 => BitConverter.ToInt32(data, offset) / 2147483648f,
            _ => 0
        };
    }
    public void Start()
    {
        try { foreach (var c in captures) c.StartRecording(); output!.Play(); }
        catch { Dispose(); throw; }
    }
    public void Dispose()
    {
        if (disposing) return;
        disposing = true;
        // Stop callbacks before releasing buffers and device handles.
        if (output != null) { output.Stop(); output.Dispose(); output = null; }
        foreach (var capture in captures) { capture.StopRecording(); capture.Dispose(); }
        captures.Clear();
    }
    private sealed class MixProvider(AudioRouter owner) : IWaveProvider
    {
        public WaveFormat WaveFormat { get; } = WaveFormat.CreateIeeeFloatWaveFormat(48000, 2);
        public int Read(byte[] buffer, int offset, int count)
        {
            int frames = count / 8; float peak = 0;
            for (int i = 0; i < frames; i++)
            {
                float value = AudioBuffer.Limit(owner.Voice.Next() + owner.Guitar.Next());
                peak = Math.Max(peak, Math.Abs(value));
                BitConverter.TryWriteBytes(buffer.AsSpan(offset + i * 8, 4), value);
                BitConverter.TryWriteBytes(buffer.AsSpan(offset + i * 8 + 4, 4), value);
            }
            float old;
            do { old = Volatile.Read(ref owner.outputPeak); if (old >= peak) break; }
            while (Interlocked.CompareExchange(ref owner.outputPeak, peak, old) != old);
            return frames * 8;
        }
    }
}
