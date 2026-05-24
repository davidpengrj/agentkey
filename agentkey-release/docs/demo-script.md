# Demo Script

1. Download `agentkey-usb-demo-0.3.3-full.tar.gz`.
2. Extract it:

   ```sh
   tar -xzf agentkey-usb-demo-0.3.3-full.tar.gz
   cd agentkey-release
   ```

3. Install to USB:

   ```sh
   ./install-to-usb.sh
   ```

4. Move the USB to a clean Mac or Linux machine.
5. Start AgentKey:

   ```sh
   cd /Volumes/USB
   ./start
   ```

6. Enter provider, model, API key, and vault password.
7. Accept the optional one-word `agent` command.
8. On your main computer, accept the first bootstrap prompt to copy local Codex skills, memories, and MCP config into the USB.
9. Run:

   ```sh
   agent --cd ~/Downloads
   ```

10. Show update:

   ```sh
   agent update
   ```

11. Show diagnostics and portable profile:

   ```sh
   agent status
   agent doctor
   agent profile export
   ```

12. Later, refresh the portable profile from your main computer:

   ```sh
   agent sync
   ```
