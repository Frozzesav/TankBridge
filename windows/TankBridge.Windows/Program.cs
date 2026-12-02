using System.Diagnostics;
using System.IO.Compression;
using System.Security.Cryptography;
using NAudio.CoreAudioApi;

namespace TankBridge;

internal static class Program
{
    [STAThread]
    static void Main() { ApplicationConfiguration.Initialize(); Application.Run(new MainForm()); }
}
internal sealed record DeviceChoice(MMDevice Device)
{
    public override string ToString() => Device.FriendlyName;
}
internal sealed class MainForm : Form
{
    private readonly MMDeviceEnumerator enumerator = new();
    private readonly List<MMDevice> devices = [];
    private readonly ComboBox voice = Selector(), guitar = Selector(), output = Selector(), channel = Selector();
    private readonly TrackBar voiceLevel = Volume(), guitarLevel = Volume();
    private readonly CheckBox voiceMute = new() { Text = "Mute / Выкл", AutoSize = true }, guitarMute = new() { Text = "Mute / Выкл", AutoSize = true };
    private readonly Label status = new() { AutoSize = true, MaximumSize = new Size(700, 0) };
    private readonly Label meters = new() { AutoSize = true };
    private readonly Button start = new() { Text = "Start / Начать", AutoSize = true }, refresh = new() { Text = "Refresh / Обновить", AutoSize = true }, install = new() { Text = "Install virtual microphone / Установить драйвер", AutoSize = true };
    private readonly System.Windows.Forms.Timer timer = new() { Interval = 100 };
    private AudioRouter? router;
    private int generation;
    static ComboBox Selector() => new() { DropDownStyle = ComboBoxStyle.DropDownList, Dock = DockStyle.Fill };
    static TrackBar Volume() => new() { Minimum = 0, Maximum = 150, Value = 70, TickFrequency = 25, Dock = DockStyle.Fill };
    public MainForm()
    {
        Text = "TankBridge 2.0 — Voice + Guitar / Голос + гитара";
        ClientSize = new Size(760, 600); MinimumSize = new Size(700, 600); AutoScaleMode = AutoScaleMode.Dpi;
        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(24), ColumnCount = 2, AutoScroll = true };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 30)); layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 70));
        Controls.Add(layout);
        void Row(string title, Control control) { int row = layout.RowCount++; layout.RowStyles.Add(new RowStyle(SizeType.AutoSize)); layout.Controls.Add(new Label { Text = title, AutoSize = true, Padding = new Padding(0, 8, 8, 8) }, 0, row); layout.Controls.Add(control, 1, row); }
        Row("Voice / Голос", voice); Row("Voice level / Громкость", voiceLevel); Row("", voiceMute);
        Row("Guitar / Гитара", guitar); Row("Channel / Канал", channel); Row("Guitar level / Громкость", guitarLevel); Row("", guitarMute);
        channel.Items.AddRange(["1", "2", "1 + 2 (average / среднее)"]); channel.SelectedIndex = 0;
        Row("Send to / Выход", output);
        var actions = new FlowLayoutPanel { AutoSize = true, Dock = DockStyle.Fill }; actions.Controls.AddRange([start, refresh]); Row("", actions);
        Row("", install);
        var links = new FlowLayoutPanel { AutoSize = true, Dock = DockStyle.Fill };
        var support = new LinkLabel { Text = "VB-CABLE by VB-Audio — donationware / Поддержать автора", AutoSize = true };
        support.LinkClicked += (_, _) => Open("https://vb-audio.com/Cable/"); links.Controls.Add(support); Row("", links);
        Row("Signal / Сигнал", meters); Row("Status / Состояние", status);
        Row("Setup / Подключение", new Label { Text = "Guitar → processor → OUT → amp; USB → PC.\nCall microphone: CABLE Output. Call speakers: headphones.\nВ созвоне: микрофон CABLE Output, звук в наушники.\nDisable noise suppression for music / Отключи шумоподавление.\nDriver installation requires administrator approval and a restart.", AutoSize = true, MaximumSize = new Size(490, 0) });
        var docs = new LinkLabel { Text = "English / Русская инструкция", AutoSize = true }; docs.LinkClicked += (_, _) => Open("https://github.com/Frozzesav/TankBridge"); Row("", docs);
        start.Click += (_, _) => { if (router != null) Stop(); else Start(); };
        refresh.Click += (_, _) => RefreshDevices(); install.Click += (_, _) => InstallDriver();
        foreach (var control in new Control[] { voiceLevel, guitarLevel, voiceMute, guitarMute })
        { if (control is TrackBar slider) slider.ValueChanged += (_, _) => Gains(); else ((CheckBox)control).CheckedChanged += (_, _) => Gains(); }
        timer.Tick += (_, _) => TickAudio(); timer.Start();
        FormClosing += (_, _) => { timer.Stop(); Stop(); foreach (var d in devices) d.Dispose(); enumerator.Dispose(); };
        RefreshDevices();
    }
    private void RefreshDevices()
    {
        string? v = (voice.SelectedItem as DeviceChoice)?.Device.ID, g = (guitar.SelectedItem as DeviceChoice)?.Device.ID, o = (output.SelectedItem as DeviceChoice)?.Device.ID;
        voice.Items.Clear(); guitar.Items.Clear(); output.Items.Clear();
        foreach (var d in devices) d.Dispose(); devices.Clear();
        try
        {
            foreach (var d in enumerator.EnumerateAudioEndPoints(DataFlow.Capture, DeviceState.Active))
            { devices.Add(d); if (!AudioRouter.IsVirtualInput(d.FriendlyName)) { voice.Items.Add(new DeviceChoice(d)); guitar.Items.Add(new DeviceChoice(d)); } }
            foreach (var d in enumerator.EnumerateAudioEndPoints(DataFlow.Render, DeviceState.Active))
            { devices.Add(d); if (AudioRouter.IsCable(d.FriendlyName)) output.Items.Add(new DeviceChoice(d)); }
            Select(voice, v, 0); Select(guitar, g, Math.Min(1, guitar.Items.Count - 1)); Select(output, o, 0);
            status.Text = output.Items.Count == 0 ? "Install the bundled VB-CABLE driver, restart Windows, then Refresh.\nУстанови VB-CABLE, перезагрузи Windows и обнови устройства." : "Choose two inputs, then Start / Выбери два входа и нажми Начать.";
        }
        catch (Exception e) { status.Text = e.Message; }
    }
    static void Select(ComboBox box, string? id, int fallback)
    { int index = box.Items.Cast<DeviceChoice>().ToList().FindIndex(d => d.Device.ID == id); box.SelectedIndex = index >= 0 ? index : box.Items.Count > 0 ? Math.Max(0, fallback) : -1; }
    private void Start()
    {
        try
        {
            if (voice.SelectedItem is not DeviceChoice v || guitar.SelectedItem is not DeviceChoice g || output.SelectedItem is not DeviceChoice o) throw new InvalidOperationException("Select both inputs and CABLE Input / Выбери входы и CABLE Input.");
            int session = ++generation;
            router = new AudioRouter(v.Device, g.Device, o.Device, channel.SelectedIndex == 2 ? 0 : channel.SelectedIndex + 1);
            router.Failed += message => { if (!IsDisposed && IsHandleCreated) BeginInvoke((Action)(() => { if (session != generation) return; Stop(); status.Text = message; })); };
            Gains(); router.Start();
            foreach (var c in new Control[] { voice, guitar, output, channel, refresh, install }) c.Enabled = false;
            start.Text = "Stop / Остановить"; status.Text = "Routing. Select CABLE Output as your call microphone.\nПередача: выбери CABLE Output как микрофон созвона.";
        }
        catch (Exception e) { Stop(); status.Text = e.Message; }
    }
    private void Gains() { if (router is { } r) { r.Voice.Gain = voiceMute.Checked ? 0 : voiceLevel.Value / 100f; r.Guitar.Gain = guitarMute.Checked ? 0 : guitarLevel.Value / 100f; } }
    private void Stop()
    { generation++; router?.Dispose(); router = null; foreach (var c in new Control[] { voice, guitar, output, channel, refresh, install }) c.Enabled = true; start.Text = "Start / Начать"; meters.Text = ""; status.Text = "Stopped / Остановлено"; }
    private void TickAudio()
    { if (router is { } r) meters.Text = $"Mic {r.Voice.TakePeak():P0} · Guitar {r.Guitar.TakePeak():P0} · Mix {r.TakeOutputPeak():P0}"; }
    private void InstallDriver()
    {
        const string expected = "BC44E8974191A5A2427D6C979E2DAB08DBB09925F3F435DFA2F0BA3E45B6EB90";
        if (MessageBox.Show("Install the original VB-CABLE driver by VB-Audio? Donationware: support is welcome at vb-cable.com. Administrator approval and restart are required.\n\nУстановить VB-CABLE от VB-Audio? Это donationware, поддержка автора приветствуется. Потребуются права администратора и перезагрузка.", "VB-CABLE", MessageBoxButtons.OKCancel, MessageBoxIcon.Information) != DialogResult.OK) return;
        try
        {
            string zip = Path.Combine(AppContext.BaseDirectory, "Drivers", "VBCABLE_Driver_Pack46.zip");
            if (Convert.ToHexString(SHA256.HashData(File.ReadAllBytes(zip))) != expected) throw new InvalidDataException("Driver archive checksum mismatch / Архив драйвера повреждён.");
            string folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "TankBridge", "Driver", Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(folder); ZipFile.ExtractToDirectory(zip, folder);
            Process.Start(new ProcessStartInfo(Path.Combine(folder, "VBCABLE_Setup_x64.exe")) { UseShellExecute = true, Verb = "runas", WorkingDirectory = folder });
            status.Text = "Complete the vendor installer, restart Windows, then open TankBridge.\nЗаверши установку, перезагрузи Windows и открой TankBridge.";
        }
        catch (Exception e) { status.Text = e.Message; }
    }
    static void Open(string url) => Process.Start(new ProcessStartInfo(url) { UseShellExecute = true });
}
