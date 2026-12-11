using System;
using System.Text;
using NativeWebSocket;
using UnityEngine;

namespace ProjectStrike
{
    [Serializable] public class ServerEnvelope
    {
        public string type;
        public string message;
        public string playerId;
        public string name;
        public string mode;
        public string roomId;
        public string selfId;
        public int position;
        public int round;
        public int durationSeconds;
        public string reason;
        public string winningTeam;
        public string state;
        public RoomData room;
        public ScoreData score;
        public PlayerData[] players;
        public PlayerData player;
        public int health;
        public int ammo;
        public Vector3Data direction;
    }
    [Serializable] public class RoomData
    {
        public string roomId;
        public string mode;
        public string status;
        public int round;
        public ScoreData score;
        public ObjectiveData objective;
        public PlayerData[] players;
    }
    [Serializable] public class ScoreData { public int alpha; public int bravo; }
    [Serializable] public class ObjectiveData { public string state; public long plantedAt; }
    [Serializable] public class Vector3Data { public float x; public float y; public float z; }
    [Serializable] public class PlayerData
    {
        public string id;
        public string name;
        public string team;
        public bool ready;
        public bool connected;
        public Vector3Data position;
        public float yaw;
        public int health;
        public int ammo;
        public int eliminations;
        public bool alive;
    }

    /// <summary>Thin WebSocket client for the PROJECT-STRIKE Node.js lobby server.</summary>
    public sealed class StrikeNetworkClient : MonoBehaviour
    {
        [Header("Server")]
        [SerializeField] private string serverUrl = "wss://YOUR-SERVER-HOST";
        [SerializeField] private string playerName = "Player";
        [SerializeField] private string joinSecret = "";

        public string Status { get; private set; } = "OFFLINE";
        public string LastMessage { get; private set; } = "";
        public string RoomId { get; private set; } = "";
        public string CurrentMode { get; private set; } = "";
        public string Team { get; private set; } = "";
        public string SelfId { get; private set; } = "";
        public int ServerAmmo { get; private set; } = 20;
        public int LocalHealth { get; private set; } = 100;
        public RoomData CurrentRoom { get; private set; }
        public bool IsConnected => socket != null && socket.State == WebSocketState.Open;
        public event Action<ServerEnvelope> MessageReceived;

        private WebSocket socket;
        private bool intentionalClose;

        public void Configure(string url, string name, string secret)
        {
            serverUrl = (url ?? "").Trim();
            playerName = string.IsNullOrWhiteSpace(name) ? "Player" : name.Trim();
            joinSecret = secret ?? "";
        }

        public async void Connect()
        {
            if (IsConnected) { SendAuth(); return; }
            if (string.IsNullOrWhiteSpace(serverUrl) ||
                serverUrl.Contains("YOUR-SERVER-HOST"))
            {
                Status = "SET SERVER URL IN INSPECTOR";
                return;
            }
            if (!serverUrl.StartsWith("wss://") && !serverUrl.StartsWith("ws://"))
            {
                Status = "URL MUST START WITH ws:// OR wss://";
                return;
            }

            intentionalClose = false;
            Status = "CONNECTING...";
            socket = new WebSocket(serverUrl);
            socket.OnOpen += () => { Status = "CONNECTED"; SendAuth(); };
            socket.OnError += error => { Status = "ERROR: " + error; };
            socket.OnClose += code =>
            {
                Status = intentionalClose ? "OFFLINE" : "DISCONNECTED";
                RoomId = "";
                CurrentRoom = null;
            };
            socket.OnMessage += bytes => HandleServerMessage(Encoding.UTF8.GetString(bytes));
            try { await socket.Connect(); }
            catch (Exception ex) { Status = "CONNECTION FAILED: " + ex.Message; }
        }

        private void SendAuth()
        {
            SendRaw("{\"type\":\"authenticate\",\"name\":\"" + Escape(playerName) +
                "\",\"secret\":\"" + Escape(joinSecret) + "\"}");
        }

        public void Queue(string mode)
        {
            if (!IsConnected) { Status = "CONNECT FIRST"; return; }
            string confirm = mode == "bomb" ? ",\"confirmBombMode\":true" : "";
            SendRaw("{\"type\":\"queue\",\"mode\":\"" + Escape(mode) + "\"" + confirm + "}");
            Status = "SEARCHING: " + mode.ToUpperInvariant();
        }

        public void CancelQueue() => SendType("cancel_queue");
        public void CreateRoom(string mode)
        {
            string confirm = mode == "bomb" ? ",\"confirmBombMode\":true" : "";
            SendRaw("{\"type\":\"create_room\",\"mode\":\"" + Escape(mode) + "\"" + confirm + "}");
        }
        public void JoinRoom(string roomId) =>
            SendRaw("{\"type\":\"join_room\",\"roomId\":\"" + Escape(roomId) + "\"}");
        public void LeaveRoom() => SendType("leave_room");
        public void SetReady(bool value) =>
            SendRaw("{\"type\":\"ready\",\"value\":" + (value ? "true" : "false") + "}");
        public void PlantObjective() => SendType("plant_objective");
        public void SendMove(Vector3 position, float yaw)
        {
            string x = position.x.ToString(System.Globalization.CultureInfo.InvariantCulture);
            string z = position.z.ToString(System.Globalization.CultureInfo.InvariantCulture);
            string angle = yaw.ToString(System.Globalization.CultureInfo.InvariantCulture);
            SendRaw("{\"type\":\"move\",\"x\":" + x + ",\"y\":0,\"z\":" + z + ",\"yaw\":" + angle + "}");
        }
        public void SendFire(Vector3 direction)
        {
            string x = direction.x.ToString(System.Globalization.CultureInfo.InvariantCulture);
            string y = direction.y.ToString(System.Globalization.CultureInfo.InvariantCulture);
            string z = direction.z.ToString(System.Globalization.CultureInfo.InvariantCulture);
            SendRaw("{\"type\":\"fire\",\"dx\":" + x + ",\"dy\":" + y + ",\"dz\":" + z + "}");
        }
        public void ReloadWeapon() => SendType("reload");
        public void DefuseObjective() => SendType("defuse_objective");

        public async void Disconnect()
        {
            if (socket == null) return;
            intentionalClose = true;
            try { await socket.Close(); }
            catch (Exception ex) { Debug.LogWarning("WebSocket close: " + ex.Message); }
        }

        private void SendType(string type) => SendRaw("{\"type\":\"" + type + "\"}");

        private void SendRaw(string json)
        {
            if (!IsConnected) { Status = "NOT CONNECTED"; return; }
            socket.SendText(json);
        }

        private void HandleServerMessage(string json)
        {
            ServerEnvelope data;
            try { data = JsonUtility.FromJson<ServerEnvelope>(json); }
            catch { LastMessage = "INVALID SERVER MESSAGE"; return; }
            if (data == null) return;
            LastMessage = data.type + (string.IsNullOrEmpty(data.message) ? "" : ": " + data.message);
            if (data.type == "joined_room" && data.room != null)
            {
                SelfId = data.selfId;
                CurrentRoom = data.room;
                RoomId = data.room.roomId;
                CurrentMode = data.room.mode;
                RefreshSelfState();
            }
            else if (data.type == "room_state" && data.room != null)
            {
                CurrentRoom = data.room;
                RoomId = data.room.roomId;
                CurrentMode = data.room.mode;
                RefreshSelfState();
            }
            else if (data.type == "left_room" || data.type == "queue_cancelled")
            {
                RoomId = "";
                CurrentRoom = null;
            }
            else if (data.type == "ammo") ServerAmmo = data.ammo;
            else if (data.type == "player_damaged" && data.playerId == SelfId) LocalHealth = data.health;
            else if (data.type == "error") Status = "SERVER: " + data.message;
            MessageReceived?.Invoke(data);
        }

        private void RefreshSelfState()
        {
            if (CurrentRoom == null || CurrentRoom.players == null) return;
            foreach (PlayerData p in CurrentRoom.players)
            {
                if (p.id != SelfId) continue;
                Team = p.team ?? "";
                LocalHealth = p.health;
                ServerAmmo = p.ammo;
                break;
            }
        }

        private void Update()
        {
#if !UNITY_WEBGL || UNITY_EDITOR
            socket?.DispatchMessageQueue();
#endif
        }

        private static string Escape(string value) =>
            (value ?? "").Replace("\\", "\\\\").Replace("\"", "\\\"")
                .Replace("\n", " ").Replace("\r", " ");

        private async void OnApplicationQuit()
        {
            if (socket != null && socket.State == WebSocketState.Open)
            {
                intentionalClose = true;
                await socket.Close();
            }
        }
    }
}