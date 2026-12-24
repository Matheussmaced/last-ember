## Conexão do 1v1 pela ponte na nuvem (WebSocket): ninguém precisa abrir porta, usar VPN ou mostrar o IP.
## Quem hospeda recebe um código de sala de 4 dígitos; quem entra digita o código. O servidor só repassa os pacotes.
## Para o resto do jogo funciona como qualquer MultiplayerPeer: anfitrião = 1, convidado = 2.
class_name RelayPeer
extends MultiplayerPeerExtension

signal room_ready(code: String)
signal failed(msg: String)
signal queued(online: int) ## entrou na fila da partida rápida
signal matched(as_host: bool) ## a fila achou um rival

var ws := WebSocketPeer.new()
var hosting := false
var code := ""
var paired := false
var status := MultiplayerPeer.CONNECTION_DISCONNECTED
var inbox: Array = [] ## pacotes recebidos
var current: PackedByteArray
var target := 0
var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var channel := 0
var sent_hello := false
var queue := false ## partida rápida: pede um rival à fila em vez de sala com código

func open(url: String, as_host: bool, room := "", by_queue := false) -> Error:
	hosting = as_host
	queue = by_queue
	code = room
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 20
	var err := ws.connect_to_url(url)
	if err == OK:
		status = MultiplayerPeer.CONNECTION_CONNECTING
	return err

func other() -> int:
	return 2 if hosting else 1

func _poll() -> void:
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not sent_hello:
			sent_hello = true
			ws.send_text(JSON.stringify({"op": "queue"} if queue else ({"op": "host"} if hosting else {"op": "join", "code": code})))
		while ws.get_available_packet_count() > 0:
			var data := ws.get_packet()
			if ws.was_string_packet():
				_control(data.get_string_from_utf8())
			elif paired:
				inbox.append(data)
	elif st == WebSocketPeer.STATE_CLOSED and status != MultiplayerPeer.CONNECTION_DISCONNECTED:
		var was_paired := paired
		status = MultiplayerPeer.CONNECTION_DISCONNECTED
		paired = false
		if was_paired:
			peer_disconnected.emit(other())
		elif not sent_hello:
			failed.emit("Não foi possível falar com o servidor. Confira sua internet.")
		else:
			failed.emit("A conexão com o servidor caiu.")

func _control(text: String) -> void:
	var msg = JSON.parse_string(text)
	if typeof(msg) != TYPE_DICTIONARY:
		return
	match str(msg.get("op", "")):
		"room":
			code = str(msg.code)
			status = MultiplayerPeer.CONNECTION_CONNECTED # o anfitrião já é o "servidor"
			room_ready.emit(code)
		"queued":
			queued.emit(int(msg.get("online", 1)))
		"match":
			hosting = bool(msg.get("host", false))
			matched.emit(hosting)
			paired = true
			status = MultiplayerPeer.CONNECTION_CONNECTED
			peer_connected.emit(other())
		"peer":
			paired = true
			peer_connected.emit(2)
		"joined":
			paired = true
			status = MultiplayerPeer.CONNECTION_CONNECTED
			peer_connected.emit(1)
		"left":
			if paired:
				paired = false
				peer_disconnected.emit(other())
		"error":
			failed.emit(str(msg.get("msg", "Erro no servidor.")))
			ws.close()

func _get_available_packet_count() -> int:
	return inbox.size()

func _get_packet_script() -> PackedByteArray:
	current = inbox.pop_front()
	return current

func _put_packet_script(p_buffer: PackedByteArray) -> Error:
	if not paired or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return ERR_UNAVAILABLE
	# com só dois jogadores, todo pacote vai para o outro lado
	if mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE and ws.get_current_outbound_buffered_amount() > 256 * 1024:
		return OK # rede engasgada: descarta fotos que já ficariam velhas
	return ws.send(p_buffer, WebSocketPeer.WRITE_MODE_BINARY)

func _get_packet_peer() -> int:
	return other()

func _get_packet_channel() -> int:
	return 0

func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return MultiplayerPeer.TRANSFER_MODE_RELIABLE

func _get_max_packet_size() -> int:
	return 1 << 20

func _set_transfer_channel(p_channel: int) -> void:
	channel = p_channel

func _get_transfer_channel() -> int:
	return channel

func _set_transfer_mode(p_mode: MultiplayerPeer.TransferMode) -> void:
	mode = p_mode

func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return mode

func _set_target_peer(p_peer: int) -> void:
	target = p_peer

func _is_server() -> bool:
	return hosting

func _close() -> void:
	ws.close()
	status = MultiplayerPeer.CONNECTION_DISCONNECTED
	paired = false
	inbox.clear()

func _disconnect_peer(_p_peer: int, _p_force: bool) -> void:
	_close()

func _get_unique_id() -> int:
	return 1 if hosting else 2

func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return status

func _is_server_relay_supported() -> bool:
	return false

func _set_refuse_new_connections(_enable: bool) -> void:
	pass

func _is_refusing_new_connections() -> bool:
	return paired
