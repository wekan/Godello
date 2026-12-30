extends ColorRect


const PASSWORD_MIN_LENGTH = 6

var is_sign_in := true

@onready var sign_up_form := $FormScroll/Center/SignUpForm as VBoxContainer
@onready var sign_in_form := $FormScroll/Center/SignInForm as VBoxContainer
@onready var sign_in_local := $FormScroll/Center/SignInLocal as VBoxContainer
@onready var settings_panel := $FormScroll/Center/SettingsPanel as VBoxContainer
@onready var settings_button := $Settings as TextureButton
@onready var settings_label := $SettingsLabel as Label
@onready var backend_local_button := $FormScroll/Center/SettingsPanel/HBoxContainer/LocalButton as Button
@onready var backend_elixir_button := $FormScroll/Center/SettingsPanel/HBoxContainer/ElixrButton as Button
@onready var first_name_input := $FormScroll/Center/SignUpForm/FirstName as LineEdit
@onready var last_name_input := $FormScroll/Center/SignUpForm/LastName as LineEdit
@onready var email_input := $FormScroll/Center/SignUpForm/Email as LineEdit
@onready var password_input := $FormScroll/Center/SignUpForm/Password as LineEdit
@onready var confirm_password_input := $FormScroll/Center/SignUpForm/ConfirmPassword as LineEdit
@onready var login_email_input := $FormScroll/Center/SignInForm/SignInEmail as LineEdit
@onready var login_password_input := $FormScroll/Center/SignInForm/SignInPassword as LineEdit


func _layout_forms():
	if size.x < 400:
		settings_label.hide()
	for form in $FormScroll/Center.get_children():
		form.custom_minimum_size.x = minf(420, size.x - 40)


func _ready():
	resized.connect(_layout_forms)
	_layout_forms()
	$VersionLabel.text = str("v ",ProjectSettings.get_setting("global/version"))
	settings_label.hide()
	_load_form()


func _input(_event):
	if Input.is_action_just_released("ui_accept"):
		if sign_in_local.visible:
			_on_sign_in_local_pressed()
		elif is_sign_in:
			_sign_in()
		elif sign_up_form.visible:
			_sign_up()

	elif Input.is_action_just_released("ui_cancel"):
		if is_sign_in and sign_in_form.visible:
			get_tree().quit()
		elif settings_panel.visible:
			settings_button.button_pressed = false
		else:
			_load_form()


func _on_SignInButton_pressed():
	_sign_in()


func _on_SignUpButton_pressed():
	_sign_up()


func _on_GoToSignUpButton_pressed():
	_show_form(sign_up_form)


func _on_GoToSignInButton_pressed():
	_show_form(sign_in_form)


func _load_form() -> void:
	if AppGlobal.backend == AppGlobal.Storage.LOCAL:
		backend_local_button.button_pressed = true
		_show_form(sign_in_local)
	elif AppGlobal.backend == AppGlobal.Storage.ELIXIR:
		backend_elixir_button.button_pressed = true
		_show_form(sign_in_form)


func _show_form(form) -> void:
	get_tree().set_group("login_panel","visible",false)
	is_sign_in = true if sign_in_form == form else false
	form.show()
	$FormScroll.scroll_vertical = 0


func _sign_in():
	var email = Utils.clean_input_text(login_email_input.get_text())
	var password = login_password_input.get_text()

	# Basic validation
	if (
		Utils.validate_not_empty_text(email, login_email_input.placeholder_text, login_email_input, self)
		and Utils.validate_email_field(login_email_input, self)
		and Utils.validate_not_empty_text(password, login_password_input.placeholder_text, login_password_input, self)
	):
		DataRepository.set_active_user(UserModel.new("1", "Member", "", email))
		SceneUtils.go_to_main_route()


func _sign_up():
	var first_name = Utils.clean_input_text(first_name_input.get_text())
	var last_name = Utils.clean_input_text(last_name_input.get_text())
	var email = Utils.clean_input_text(email_input.get_text())
	var password = password_input.get_text()
	var confirm_password = confirm_password_input.get_text()

	# Basic validation
	if (
		Utils.validate_not_empty_text(first_name, first_name_input.placeholder_text, first_name_input, self)
		and Utils.validate_not_empty_text(last_name, last_name_input.placeholder_text, last_name_input, self)
		and Utils.validate_not_empty_text(email, email_input.placeholder_text, email_input, self)
		and Utils.validate_email_field(email_input, self)
		and Utils.validate_not_empty_text(password, password_input.placeholder_text, password_input, self)
		and Utils.validate_not_empty_text(confirm_password, confirm_password_input.placeholder_text, confirm_password_input, self)
	):
		# Password validation
		if password.length() < PASSWORD_MIN_LENGTH:
			SceneUtils.create_single_error_popup("Password must contain at least " + str(PASSWORD_MIN_LENGTH) + " characters.", password_input, self)
		elif password != confirm_password:
			SceneUtils.create_single_error_popup("Confirm password does not match Password.", confirm_password_input, self)
		# All good, sign up
		else:
			print("TODO: SIGN UP!")
			var user = UserModel.new(UUID.v4(), first_name, last_name, email)
			DataRepository.set_active_user(user)
			SceneUtils.go_to_main_route()


func _on_settings_toggled(toggle: bool) -> void:
	if toggle:
		_show_form(settings_panel)
		settings_button.modulate = Color("61bd4f")
	else:
		settings_panel.hide()
		settings_label.hide()
		settings_button.button_pressed = false
		settings_button.modulate = Color.WHITE
		_load_form()


func _on_settings_mouse_entered() -> void:
	if !settings_label.visible and size.x >= 400:
		settings_label.show()
		var tween = create_tween().set_parallel()
		tween.tween_property(settings_label, "modulate:a", 1.0, 0.2).from(0.0)
		tween.tween_property(settings_button, "rotation_degrees", 180.0, 0.2).from(0.0).set_trans(Tween.TRANS_BOUNCE)


func _on_settings_mouse_exited() -> void:
	if !settings_button.button_pressed:
		settings_label.hide()


func _on_sign_in_local_pressed() -> void:
	DataRepository.set_active_user(AppGlobal.local_owner)
	SceneUtils.go_to_main_route()


func _on_local_button_toggled(toggled: bool) -> void:
	if toggled:
		AppGlobal.set_backend(AppGlobal.Storage.LOCAL)


func _on_elixr_button_toggled(toggled: bool) -> void:
	if toggled:
		AppGlobal.set_backend(AppGlobal.Storage.ELIXIR)
