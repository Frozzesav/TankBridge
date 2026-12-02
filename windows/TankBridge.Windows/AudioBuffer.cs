namespace TankBridge;

// One capture writer, one playback reader. Levels/settings are read by the UI.
public sealed class AudioBuffer
{
    private const int Capacity = 65536;
    private readonly float[] samples = new float[Capacity];
    private long read, write, received;
    private double phase;
    private bool primed;
    private float gain = .7f, peak;
    private readonly double ratio;
    public AudioBuffer(double inputRate, double outputRate = 48000)
    {
        if (inputRate <= 0 || outputRate <= 0) throw new ArgumentOutOfRangeException(nameof(inputRate));
        ratio = inputRate / outputRate;
    }
    public float Gain { get => Volatile.Read(ref gain); set => Volatile.Write(ref gain, value); }
    public long Received => Interlocked.Read(ref received);
    public float TakePeak() => Interlocked.Exchange(ref peak, 0);
    public void Push(ReadOnlySpan<float> source)
    {
        long w = write, r = Volatile.Read(ref read);
        float p = 0;
        foreach (float raw in source)
        {
            float value = float.IsFinite(raw) ? raw : 0;
            p = Math.Max(p, Math.Abs(value));
            if (w - r < Capacity) samples[(int)(w++ % Capacity)] = value;
        }
        Volatile.Write(ref write, w);
        Interlocked.Add(ref received, source.Length);
        float old;
        do { old = Volatile.Read(ref peak); if (old >= p) break; }
        while (Interlocked.CompareExchange(ref peak, p, old) != old);
    }
    public float Next()
    {
        long r = read, w = Volatile.Read(ref write), n = w - r;
        if (!primed) { if (n < 1024) return 0; primed = true; }
        if (n < 4) { primed = false; phase = 0; return 0; }
        if (n > 8192) { r = w - 2048; n = 2048; phase = 0; }
        float a = samples[(int)(r % Capacity)], b = samples[(int)((r + 1) % Capacity)];
        float result = (a + (b - a) * (float)phase) * Gain;
        phase += ratio * (1 + Math.Clamp((n - 1536) / 300000.0, -.005, .005));
        long advance = Math.Min((long)phase, n - 2); phase -= advance;
        Volatile.Write(ref read, r + advance);
        return result;
    }
    public static float Limit(float value) => Math.Clamp(value, -.98f, .98f);
}
