extends Node
class_name FirebaseAuth

signal auth_succeeded(player_id: String, email: String)
signal auth_failed(message: String)

var id_token := ""
var refresh_token := ""
var user_uid := ""
var player_id := ""
var user_email := ""

func register_email(email: String, password: String) -> void:
    await _authenticate("accounts:signUp", email, password, true)

func login_email(email: String, password: String) -> void:
    await _authenticate("accounts:signInWithPassword", email, password, false)

func _authenticate(endpoint: String, email: String, password: String, create_profile: bool) -> void:
    if not _is_configured():
        auth_failed.emit("Firebase setup is incomplete. Add the Web API key and Realtime Database URL.")
        return
    if email.strip_edges().is_empty() or password.length() < 6:
        auth_failed.emit("Enter a valid email and a password with at least 6 characters.")
        return
    var payload := {"email": email.strip_edges(), "password": password, "returnSecureToken": true}
    var response: Dictionary = await _request_json(
        "https://identitytoolkit.googleapis.com/v1/" + endpoint + "?key=" + FirebaseConfig.WEB_API_KEY,
        HTTPClient.METHOD_POST,
        payload
    )
    if not response.get("ok", false):
        auth_failed.emit(str(response.get("error", "Authentication failed.")))
        return
    var data: Dictionary = response.get("data", {})
    id_token = str(data.get("idToken", ""))
    refresh_token = str(data.get("refreshToken", ""))
    user_uid = str(data.get("localId", ""))
    user_email = str(data.get("email", email))
    if user_uid.is_empty() or id_token.is_empty():
        auth_failed.emit("Firebase returned incomplete account details.")
        return
    player_id = "FL27-" + user_uid.substr(0, 8).to_upper()
    if create_profile:
        var profile := {
            "player_id": player_id,
            "email": user_email,
            "coins": 50,
            "players": [],
            "created_at_unix": int(Time.get_unix_time_from_system())
        }
        var saved: Dictionary = await _request_json(
            FirebaseConfig.DATABASE_URL.rstrip("/") + "/users/" + user_uid + ".json?auth=" + id_token,
            HTTPClient.METHOD_PUT,
            profile
        )
        if not saved.get("ok", false):
            auth_failed.emit("Account created, but profile save failed. Check Realtime Database setup and rules.")
            return
    auth_succeeded.emit(player_id, user_email)

func save_profile(profile: Dictionary) -> bool:
    if id_token.is_empty() or user_uid.is_empty() or not _is_configured():
        auth_failed.emit("Log in before saving player data.")
        return false
    profile["player_id"] = player_id
    profile["email"] = user_email
    var result: Dictionary = await _request_json(
        FirebaseConfig.DATABASE_URL.rstrip("/") + "/users/" + user_uid + ".json?auth=" + id_token,
        HTTPClient.METHOD_PATCH,
        profile
    )
    if not result.get("ok", false):
        auth_failed.emit(str(result.get("error", "Could not save player profile.")))
        return false
    return true

func _is_configured() -> bool:
    return not FirebaseConfig.WEB_API_KEY.begins_with("PASTE_") and not FirebaseConfig.DATABASE_URL.begins_with("PASTE_")

func _request_json(url: String, method: int, payload: Dictionary) -> Dictionary:
    var request := HTTPRequest.new()
    add_child(request)
    var headers := PackedStringArray(["Content-Type: application/json"])
    var start_error := request.request(url, headers, method, JSON.stringify(payload))
    if start_error != OK:
        request.queue_free()
        return {"ok": false, "error": "Could not start network request."}
    var result: Array = await request.request_completed
    request.queue_free()
    var response_code: int = result[1]
    var body: PackedByteArray = result[3]
    var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
    if response_code < 200 or response_code >= 300:
        var message := "Firebase request failed (HTTP " + str(response_code) + ")."
        if parsed is Dictionary:
            var error_data: Dictionary = parsed.get("error", {})
            message = str(error_data.get("message", message))
        return {"ok": false, "error": message}
    return {"ok": true, "data": parsed if parsed is Dictionary else {}}
