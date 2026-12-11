using System.Collections.Generic;
using UnityEngine;

namespace ProjectStrike
{
    public sealed class TrainingRangeBootstrap : MonoBehaviour
    {
        private enum ScreenState { Menu, Playing }
        private ScreenState state = ScreenState.Menu;

        private FPSPlayerController player;
        private Camera playerCamera;
        private int score;
        private int ammo = 20;
        private const int MagazineSize = 20;
        private float nextShot;
        private float messageUntil;
        private string message = "TRAINING RANGE";
        private int leftFinger = -1;
        private int lookFinger = -1;
        private Vector2 leftStart;
        private Vector2 leftCurrent;
        private Vector2 lastLook;
        private Vector2 moveValue;
        private bool reloadRequested;
        private StrikeNetworkClient network;
        private bool showOnlineMenu;
        private string serverUrlInput = "wss://YOUR-SERVER-HOST";
        private string playerNameInput = "Player";
        private string roomCodeInput = "";
        private Vector2 onlineScroll;
        private readonly Dictionary<string, GameObject> remotePlayers = new Dictionary<string, GameObject>();
        private readonly Dictionary<string, Vector3> remoteTargets = new Dictionary<string, Vector3>();
        private float nextNetworkMove;
        private bool onlineMatchActive;
        private GameObject arenaRoot;

        private static TrainingRangeBootstrap instance;

        public static void AddScore(int amount)
        {
            if (instance != null)
                instance.score += amount;
        }

        private void Awake()
        {
            instance = this;
            network = gameObject.AddComponent<StrikeNetworkClient>();
            network.MessageReceived += HandleNetworkMessage;
            Application.targetFrameRate = 60;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;
        }

        private void Update()
        {
            if (onlineMatchActive && (network == null || !network.IsConnected))
            {
                onlineMatchActive = false;
                state = ScreenState.Menu;
                ClearRemotePlayers();
                if (arenaRoot != null) Destroy(arenaRoot);
                arenaRoot = null;
                player = null;
                playerCamera = null;
                message = "CONNECTION LOST";
                messageUntil = Time.time + 3f;
            }
            if (state != ScreenState.Playing || player == null)
                return;

            HandleTouchInput();
            foreach (KeyValuePair<string, GameObject> entry in remotePlayers)
            {
                if (entry.Value != null && remoteTargets.TryGetValue(entry.Key, out Vector3 target))
                    entry.Value.transform.position = Vector3.Lerp(entry.Value.transform.position,
                        target, Time.deltaTime * 12f);
            }
            if (onlineMatchActive && network != null && network.IsConnected &&
                network.CurrentRoom != null && network.CurrentRoom.status == "playing" &&
                Time.time >= nextNetworkMove)
            {
                nextNetworkMove = Time.time + 0.08f;
                network.SendMove(player.transform.position, player.transform.eulerAngles.y);
            }
#if UNITY_EDITOR || UNITY_STANDALONE
            if (Input.GetMouseButtonDown(0))
                Shoot();
            if (Input.GetKeyDown(KeyCode.R))
                Reload();
#endif
            if (reloadRequested)
            {
                reloadRequested = false;
                Reload();
            }
        }

        private void HandleTouchInput()
        {
            for (int i = 0; i < Input.touchCount; i++)
            {
                Touch touch = Input.GetTouch(i);
                Vector2 pos = touch.position;

                if (touch.phase == TouchPhase.Began)
                {
                    if (IsTouchOverHud(pos)) continue;
                    if (pos.x < Screen.width * 0.45f && leftFinger == -1)
                    {
                        leftFinger = touch.fingerId;
                        leftStart = pos;
                        leftCurrent = pos;
                    }
                    else if (pos.x >= Screen.width * 0.45f && lookFinger == -1)
                    {
                        lookFinger = touch.fingerId;
                        lastLook = pos;
                    }
                }
                else if (touch.fingerId == leftFinger)
                {
                    leftCurrent = pos;
                    Vector2 delta = (leftCurrent - leftStart) / Mathf.Max(1f, Screen.height * 0.12f);
                    moveValue = Vector2.ClampMagnitude(delta, 1f);
                    player.SetMoveInput(moveValue);
                    if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
                    {
                        leftFinger = -1;
                        moveValue = Vector2.zero;
                        player.SetMoveInput(Vector2.zero);
                    }
                }
                else if (touch.fingerId == lookFinger)
                {
                    Vector2 delta = pos - lastLook;
                    lastLook = pos;
                    player.AddLookInput(delta * 0.12f);
                    if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
                        lookFinger = -1;
                }
            }
        }

        private bool IsTouchOverHud(Vector2 touchPosition)
        {
            Vector2 guiPoint = new Vector2(touchPosition.x, Screen.height - touchPosition.y);
            float buttonSize = Mathf.Clamp(Screen.height * 0.12f, 64, 112);
            Rect fire = new Rect(Screen.width - buttonSize - 24,
                Screen.height - buttonSize - 28, buttonSize, buttonSize);
            Rect reload = new Rect(Screen.width - buttonSize - 24,
                Screen.height - buttonSize * 2f - 42, buttonSize, 48);
            if (fire.Contains(guiPoint) || reload.Contains(guiPoint)) return true;

            if (network != null && network.CurrentRoom != null)
            {
                float buttonW = Mathf.Clamp(Screen.width * 0.16f, 100f, 150f);
                Rect ready = new Rect(14, Screen.height - 94, buttonW, 38);
                Rect leave = new Rect(14, Screen.height - 50, buttonW, 38);
                Rect objective = new Rect(buttonW + 24, Screen.height - 94, buttonW, 38);
                if (ready.Contains(guiPoint) || leave.Contains(guiPoint) || objective.Contains(guiPoint))
                    return true;
            }
            return false;
        }

        private void StartTraining()
        {
            state = ScreenState.Playing;
            score = 0;
            ammo = MagazineSize;
            TrainingTarget.ResetHits();
            BuildArena();
            message = "TRAINING STARTED";
            messageUntil = Time.time + 2f;
        }

        private void BuildArena()
        {
            ClearRemotePlayers();
            if (arenaRoot != null) Destroy(arenaRoot);
            arenaRoot = new GameObject("Generated Arena");
            CreatePrimitive(PrimitiveType.Plane, "Arena Floor", new Vector3(0, 0, 0),
                new Vector3(8, 1, 10), new Color(0.19f, 0.22f, 0.23f));

            CreateWall("Back Wall", new Vector3(0, 2, 20), new Vector3(16, 4, 0.5f));
            CreateWall("Left Wall", new Vector3(-8, 2, 10), new Vector3(0.5f, 4, 20));
            CreateWall("Right Wall", new Vector3(8, 2, 10), new Vector3(0.5f, 4, 20));

            for (int i = 0; i < 5; i++)
            {
                float x = (i - 2) * 2.8f;
                CreatePrimitive(PrimitiveType.Cube, "Lane Marker",
                    new Vector3(x, 0.015f, 8), new Vector3(0.06f, 0.02f, 12),
                    new Color(0.85f, 0.72f, 0.28f));
            }

            for (int i = 0; i < 4; i++)
            {
                float x = (i - 1.5f) * 3.2f;
                CreateTarget(new Vector3(x, 1.1f, 15f - (i % 2) * 2f));
            }

            // Moving practice bots add a simple tracking challenge.
            CreatePatrolBot(new Vector3(-3.2f, 1.1f, 12f), new Color(0.18f, 0.62f, 0.88f));
            CreatePatrolBot(new Vector3(0f, 1.1f, 16f), new Color(0.22f, 0.78f, 0.58f));
            CreatePatrolBot(new Vector3(3.2f, 1.1f, 13f), new Color(0.72f, 0.48f, 0.9f));

            GameObject playerObject = new GameObject("Player");
            playerObject.transform.SetParent(arenaRoot.transform, false);
            playerObject.transform.position = new Vector3(0, 1.05f, 2);
            CharacterController cc = playerObject.AddComponent<CharacterController>();
            cc.height = 1.8f;
            cc.radius = 0.32f;
            cc.center = new Vector3(0, 0, 0);

            player = playerObject.AddComponent<FPSPlayerController>();
            GameObject pivot = new GameObject("Camera Pivot");
            pivot.transform.SetParent(playerObject.transform, false);
            pivot.transform.localPosition = new Vector3(0, 0.62f, 0);
            player.ConfigureCameraPivot(pivot.transform);

            GameObject cameraObject = new GameObject("Player Camera");
            cameraObject.transform.SetParent(pivot.transform, false);
            cameraObject.transform.localPosition = Vector3.zero;
            playerCamera = cameraObject.AddComponent<Camera>();
            playerCamera.tag = "MainCamera";
            playerCamera.fieldOfView = 78f;
            cameraObject.AddComponent<AudioListener>();

            RenderSettings.ambientLight = new Color(0.52f, 0.56f, 0.62f);
            GameObject sun = new GameObject("Arena Sun");
            sun.transform.SetParent(arenaRoot.transform, false);
            Light light = sun.AddComponent<Light>();
            light.type = LightType.Directional;
            light.intensity = 1.1f;
            sun.transform.rotation = Quaternion.Euler(48, -28, 0);
        }

        private void CreateTarget(Vector3 position)
        {
            GameObject target = GameObject.CreatePrimitive(PrimitiveType.Capsule);
            target.transform.SetParent(arenaRoot.transform, true);
            target.name = "Practice Target";
            target.transform.position = position;
            target.transform.localScale = new Vector3(0.8f, 1.1f, 0.55f);
            target.GetComponent<Renderer>().material.color = new Color(0.88f, 0.34f, 0.18f);
            target.AddComponent<TrainingTarget>();
        }

        private void CreatePatrolBot(Vector3 position, Color color)
        {
            GameObject bot = GameObject.CreatePrimitive(PrimitiveType.Capsule);
            bot.transform.SetParent(arenaRoot.transform, true);
            bot.name = "Moving Practice Bot";
            bot.transform.position = position;
            bot.transform.localScale = new Vector3(0.72f, 1.05f, 0.58f);
            bot.GetComponent<Renderer>().material.color = color;
            bot.AddComponent<TrainingTarget>();
            bot.AddComponent<PatrolTrainingBot>();
        }

        private void CreateWall(string name, Vector3 position, Vector3 scale)
        {
            CreatePrimitive(PrimitiveType.Cube, name, position, scale,
                new Color(0.28f, 0.32f, 0.34f));
        }

        private GameObject CreatePrimitive(PrimitiveType type, string name, Vector3 position,
            Vector3 scale, Color color)
        {
            GameObject obj = GameObject.CreatePrimitive(type);
            if (arenaRoot != null) obj.transform.SetParent(arenaRoot.transform, true);
            obj.name = name;
            obj.transform.position = position;
            obj.transform.localScale = scale;
            Renderer renderer = obj.GetComponent<Renderer>();
            if (renderer != null)
                renderer.material.color = color;
            return obj;
        }

        private void Shoot()
        {
            int availableAmmo = onlineMatchActive && network != null ? network.ServerAmmo : ammo;
            if (Time.time < nextShot || availableAmmo <= 0 || playerCamera == null)
                return;

            nextShot = Time.time + 0.16f;
            if (onlineMatchActive && network != null && network.CurrentRoom != null &&
                network.CurrentRoom.status == "playing")
            {
                Vector3 aim = playerCamera.transform.forward;
                aim.y = 0f;
                if (aim.sqrMagnitude > 0.001f) aim.Normalize();
                network.SendFire(aim);
                return;
            }
            ammo--;

            if (Physics.Raycast(playerCamera.transform.position, playerCamera.transform.forward,
                out RaycastHit hit, 100f))
            {
                TrainingTarget target = hit.collider.GetComponent<TrainingTarget>();
                if (target != null)
                    target.Hit();
            }
        }

        private void Reload()
        {
            if (ammo == MagazineSize)
                return;
            if (onlineMatchActive && network != null && network.CurrentRoom != null)
            {
                network.ReloadWeapon();
                return;
            }
            ammo = MagazineSize;
            message = "MAGAZINE READY";
            messageUntil = Time.time + 1.2f;
        }

        private void OnGUI()
        {
            GUI.skin.button.fontSize = Mathf.Max(16, Screen.height / 38);
            GUI.skin.label.fontSize = Mathf.Max(16, Screen.height / 38);

            if (state == ScreenState.Menu)
            {
                DrawMenu();
                return;
            }

            DrawHud();
        }

        private void HandleNetworkMessage(ServerEnvelope data)
        {
            if (data == null) return;
            if (data.type == "round_started" ||
                (data.type == "room_state" && data.room != null && data.room.status == "playing"))
            {
                if (!onlineMatchActive) StartOnlineArena();
                if (player != null) player.enabled = true;
                if (data.room != null) ApplyRoomPlayers(data.room.players);
                else if (network.CurrentRoom != null) ApplyRoomPlayers(network.CurrentRoom.players);
            }
            else if (data.type == "world_snapshot")
                ApplyRoomPlayers(data.players);
            else if (data.type == "player_moved" && data.player != null)
                ApplyRemotePlayer(data.player);
            else if (data.type == "player_eliminated")
            {
                if (remotePlayers.TryGetValue(data.playerId, out GameObject avatar))
                    avatar.SetActive(false);
                if (data.playerId == network.SelfId)
                {
                    if (player != null) player.enabled = false;
                    message = "YOU ARE OUT — WAIT FOR NEXT ROUND";
                    messageUntil = Time.time + 3f;
                }
            }
            else if (data.type == "left_room")
            {
                onlineMatchActive = false;
                state = ScreenState.Menu;
                ClearRemotePlayers();
                if (arenaRoot != null) Destroy(arenaRoot);
                arenaRoot = null;
                player = null;
                playerCamera = null;
            }
            else if (data.type == "round_ended")
            {
                message = "ROUND FINISHED";
                messageUntil = Time.time + 3f;
            }
        }

        private void StartOnlineArena()
        {
            onlineMatchActive = true;
            state = ScreenState.Playing;
            score = 0;
            ammo = MagazineSize;
            BuildArena();
            if (network.CurrentRoom != null && network.CurrentRoom.players != null)
            {
                foreach (PlayerData p in network.CurrentRoom.players)
                {
                    if (p.id == network.SelfId && p.position != null)
                    {
                        player.transform.position = new Vector3(p.position.x, 1.05f, p.position.z);
                        player.transform.rotation = Quaternion.Euler(0f, p.yaw, 0f);
                        break;
                    }
                }
                ApplyRoomPlayers(network.CurrentRoom.players);
            }
            message = "ONLINE ROUND STARTED";
            messageUntil = Time.time + 2f;
        }

        private void ApplyRoomPlayers(PlayerData[] players)
        {
            if (players == null) return;
            foreach (PlayerData data in players)
                ApplyRemotePlayer(data);
        }

        private void ApplyRemotePlayer(PlayerData data)
        {
            if (data == null || string.IsNullOrEmpty(data.id) || data.id == network.SelfId ||
                data.position == null) return;
            if (!remotePlayers.TryGetValue(data.id, out GameObject avatar))
            {
                avatar = GameObject.CreatePrimitive(PrimitiveType.Capsule);
                avatar.name = "Remote Player " + data.name;
                avatar.transform.localScale = new Vector3(0.72f, 1f, 0.72f);
                Renderer renderer = avatar.GetComponent<Renderer>();
                renderer.material.color = data.team == "alpha"
                    ? new Color(0.2f, 0.55f, 0.95f)
                    : new Color(0.95f, 0.48f, 0.18f);
                remotePlayers[data.id] = avatar;
            }
            avatar.SetActive(data.alive);
            Vector3 target = new Vector3(data.position.x, 1f, data.position.z);
            if (!remoteTargets.ContainsKey(data.id)) avatar.transform.position = target;
            remoteTargets[data.id] = target;
            avatar.transform.rotation = Quaternion.Euler(0f, data.yaw, 0f);
        }

        private void ClearRemotePlayers()
        {
            foreach (GameObject avatar in remotePlayers.Values)
                if (avatar != null) Destroy(avatar);
            remotePlayers.Clear();
            remoteTargets.Clear();
        }

        private void DrawMenu()
        {
            GUI.color = new Color(0.035f, 0.055f, 0.075f, 0.96f);
            GUI.DrawTexture(new Rect(0, 0, Screen.width, Screen.height), Texture2D.whiteTexture);
            GUI.color = Color.white;

            float panelW = Mathf.Min(620, Screen.width - 36);
            float panelH = Mathf.Min(420, Screen.height - 36);
            Rect panel = new Rect((Screen.width - panelW) / 2, (Screen.height - panelH) / 2,
                panelW, panelH);

            GUI.color = new Color(0.08f, 0.12f, 0.15f, 1);
            GUI.Box(panel, GUIContent.none);
            GUI.color = Color.white;

            GUIStyle title = new GUIStyle(GUI.skin.label);
            title.fontSize = Mathf.Max(30, Screen.height / 16);
            title.fontStyle = FontStyle.Bold;
            title.alignment = TextAnchor.MiddleCenter;
            GUI.Label(new Rect(panel.x + 12, panel.y + 38, panel.width - 24, 70),
                "PROJECT-STRIKE", title);

            GUIStyle subtitle = new GUIStyle(GUI.skin.label);
            subtitle.fontSize = Mathf.Max(14, Screen.height / 48);
            subtitle.alignment = TextAnchor.MiddleCenter;
            GUI.Label(new Rect(panel.x + 18, panel.y + 112, panel.width - 36, 44),
                "MOBILE FPS  /  TRAINING PROTOTYPE", subtitle);

            if (!showOnlineMenu)
            {
                Rect button = new Rect(panel.x + panel.width * 0.18f,
                    panel.y + panel.height * 0.52f, panel.width * 0.64f, 54);
                if (GUI.Button(button, "START TRAINING")) StartTraining();
                Rect online = new Rect(button.x, button.y + 64, button.width, 44);
                if (GUI.Button(online, "ONLINE MATCHES")) showOnlineMenu = true;
                GUI.Label(new Rect(panel.x + 16, panel.y + panel.height - 38,
                    panel.width - 32, 24), "Offline practice prototype");
                return;
            }

            float x = 0;
            float w = panel.width - 56;
            onlineScroll = GUI.BeginScrollView(new Rect(panel.x + 10, panel.y + 90,
                panel.width - 20, panel.height - 102), onlineScroll,
                new Rect(0, 0, w, 600));
            float y = 0;
            float row = Mathf.Clamp(panel.height * 0.085f, 25f, 34f);
            GUI.Label(new Rect(x, y, w, 22), "SERVER ADDRESS (WSS)");
            y += 22;
            serverUrlInput = GUI.TextField(new Rect(x, y, w, row), serverUrlInput);
            y += row + 4;
            GUI.Label(new Rect(x, y, w, 20), "PLAYER NAME");
            y += 20;
            playerNameInput = GUI.TextField(new Rect(x, y, w, row), playerNameInput);
            y += row + 5;
            if (GUI.Button(new Rect(x, y, w, row + 3), "CONNECT"))
            {
                network.Configure(serverUrlInput, playerNameInput, "");
                network.Connect();
            }
            y += row + 7;
            GUI.Label(new Rect(x, y, w, 20), "STATUS: " + network.Status);
            y += 21;
            float gap = 5;
            float bw = (w - gap * 2) / 3;
            if (GUI.Button(new Rect(x, y, bw, row + 5), "DUEL 1v1")) network.Queue("duel");
            if (GUI.Button(new Rect(x + bw + gap, y, bw, row + 5), "COMP 5v5")) network.Queue("competitive");
            if (GUI.Button(new Rect(x + (bw + gap) * 2, y, bw, row + 5), "BOMB 5v5")) network.Queue("bomb");
            y += row + 8;
            GUI.Label(new Rect(x, y, w, 20), "PRIVATE ROOM CODE");
            y += 20;
            roomCodeInput = GUI.TextField(new Rect(x, y, w, row), roomCodeInput);
            y += row + 5;
            if (GUI.Button(new Rect(x, y, bw, row + 3), "CREATE DUEL")) network.CreateRoom("duel");
            if (GUI.Button(new Rect(x + bw + gap, y, bw, row + 3), "CREATE 5v5")) network.CreateRoom("competitive");
            if (GUI.Button(new Rect(x + (bw + gap) * 2, y, bw, row + 3), "CREATE BOMB")) network.CreateRoom("bomb");
            y += row + 5;
            if (GUI.Button(new Rect(x, y, bw, row + 3), "JOIN ROOM")) network.JoinRoom(roomCodeInput);
            if (GUI.Button(new Rect(x + bw + gap, y, bw, row + 3), "CANCEL")) network.CancelQueue();
            if (GUI.Button(new Rect(x + (bw + gap) * 2, y, bw, row + 3), "DISCONNECT")) network.Disconnect();
            y += row + 6;
            if (GUI.Button(new Rect(x, y, w, row + 2), "BACK")) showOnlineMenu = false;
            y += row + 5;
            if (!string.IsNullOrEmpty(network.RoomId))
            {
                GUI.Label(new Rect(x, y, w, 22),
                    "ROOM CODE: " + network.RoomId + "  MODE: " + network.CurrentMode);
                y += 24;
                if (GUI.Button(new Rect(x, y, bw, row + 3), "READY")) network.SetReady(true);
                if (GUI.Button(new Rect(x + bw + gap, y, bw, row + 3), "LEAVE ROOM")) network.LeaveRoom();
                y += row + 5;
                if (network.CurrentRoom != null && network.CurrentRoom.players != null)
                {
                    GUI.Label(new Rect(x, y, w, 22), "PLAYERS");
                    y += 22;
                    foreach (PlayerData p in network.CurrentRoom.players)
                    {
                        GUI.Label(new Rect(x, y, w, 20),
                            p.name + "  /  " + p.team.ToUpperInvariant() + "  /  " +
                            (p.ready ? "READY" : "NOT READY"));
                        y += 20;
                    }
                }
            }
            GUI.EndScrollView();
        }

        private void DrawHud()
        {
            GUI.color = new Color(0.02f, 0.04f, 0.05f, 0.72f);
            GUI.DrawTexture(new Rect(14, 14, 210, 88), Texture2D.whiteTexture);
            GUI.color = Color.white;
            GUI.Label(new Rect(26, 22, 190, 30), "SCORE  " + score);
            int shownAmmo = onlineMatchActive && network != null ? network.ServerAmmo : ammo;
            GUI.Label(new Rect(26, 56, 190, 30), "AMMO  " + shownAmmo + " / " + MagazineSize);

            float cx = Screen.width * 0.5f;
            float cy = Screen.height * 0.5f;
            GUI.DrawTexture(new Rect(cx - 1, cy - 10, 2, 20), Texture2D.whiteTexture);
            GUI.DrawTexture(new Rect(cx - 10, cy - 1, 20, 2), Texture2D.whiteTexture);

            float buttonSize = Mathf.Clamp(Screen.height * 0.12f, 64, 112);
            Rect fire = new Rect(Screen.width - buttonSize - 24,
                Screen.height - buttonSize - 28, buttonSize, buttonSize);
            if (GUI.Button(fire, "FIRE"))
                Shoot();

            Rect reload = new Rect(Screen.width - buttonSize - 24,
                Screen.height - buttonSize * 2f - 42, buttonSize, 48);
            if (GUI.Button(reload, "RELOAD"))
                Reload();

            if (network != null && network.CurrentRoom != null)
            {
                RoomData room = network.CurrentRoom;
                GUI.Label(new Rect(14, 108, 310, 26),
                    "ONLINE " + room.mode.ToUpperInvariant() + "  " + room.status.ToUpperInvariant());
                GUI.Label(new Rect(14, 134, 310, 24),
                    "ROUND " + room.round + "  " + room.score.alpha + " : " + room.score.bravo);
                GUI.Label(new Rect(14, 158, 310, 24),
                    "HP " + network.LocalHealth + "   TEAM " + network.Team.ToUpperInvariant());
                float onlineButtonW = Mathf.Clamp(Screen.width * 0.16f, 100f, 150f);
                if (GUI.Button(new Rect(14, Screen.height - 94, onlineButtonW, 38), "READY"))
                    network.SetReady(true);
                if (GUI.Button(new Rect(14, Screen.height - 50, onlineButtonW, 38), "LEAVE"))
                    network.LeaveRoom();
                if (room.objective != null && room.objective.state == "idle" &&
                    network.Team == "alpha" &&
                    GUI.Button(new Rect(onlineButtonW + 24, Screen.height - 94, onlineButtonW, 38), "PLANT"))
                    network.PlantObjective();
                if (room.objective != null && room.objective.state == "active" &&
                    network.Team == "bravo" &&
                    GUI.Button(new Rect(onlineButtonW + 24, Screen.height - 94, onlineButtonW, 38), "DEFUSE"))
                    network.DefuseObjective();
            }

            if (Time.time < messageUntil)
            {
                GUIStyle style = new GUIStyle(GUI.skin.label);
                style.fontSize = 22;
                style.alignment = TextAnchor.MiddleCenter;
                GUI.Label(new Rect(0, 100, Screen.width, 40), message, style);
            }

            GUIStyle hint = new GUIStyle(GUI.skin.label);
            hint.fontSize = 13;
            hint.alignment = TextAnchor.LowerCenter;
            GUI.Label(new Rect(0, Screen.height - 24, Screen.width, 20),
                "LEFT SIDE: MOVE   •   RIGHT SIDE: LOOK   •   FIRE / RELOAD");
        }
    }
}