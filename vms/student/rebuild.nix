{
  # A student who can activate their own configuration administers this VM.
  security.sudo = {
    enable = true;
    extraRules = [
      {
        users = [ "student" ];
        commands = [
          {
            command = "ALL";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
  };
}
