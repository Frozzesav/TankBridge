using TankBridge;
foreach (int rate in new[] {44100, 48000, 96000})
{
    var buffer = new AudioBuffer(rate) { Gain = 1 };
    float[] input = new float[rate / 100]; long frame = 0; int crossings = 0, measured = 0; double energy = 0; float last = 0;
    for (int block = 0; block < 6000; block++)
    {
        for (int i = 0; i < input.Length; i++, frame++) input[i] = .5f * (float)Math.Sin(2 * Math.PI * 440 * frame / rate);
        buffer.Push(input);
        for (int i = 0; i < 480; i++)
        { float v = buffer.Next(); if (!float.IsFinite(v) || Math.Abs(v) > .501f) throw new Exception("Invalid signal"); if (block >= 100) { if (last < 0 && v >= 0) crossings++; energy += v * v; measured++; } last = v; }
    }
    double hz = crossings / (measured / 48000.0), rms = Math.Sqrt(energy / measured);
    if (Math.Abs(hz - 440) > 2 || rms < .34 || rms > .36) throw new Exception($"Resampling failed {rate}: {hz}, {rms}");
    buffer.Gain = 0; for (int i = 0; i < 1000; i++) if (buffer.Next() != 0) throw new Exception("Mute failed");
    Console.WriteLine($"PASS {rate} → 48000 Hz, 60 sec: {hz:F2} Hz, RMS {rms:F3}, mute");
}
if (AudioBuffer.Limit(2) != .98f || AudioBuffer.Limit(-2) != -.98f) throw new Exception("Limiter failed");
var empty = new AudioBuffer(48000); for(int i=0;i<100;i++) if(empty.Next()!=0) throw new Exception("Underrun failed");
empty.Push(new float[] {float.NaN,float.PositiveInfinity});
Console.WriteLine("PASS limiter, underrun, nonfinite input");
