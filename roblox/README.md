# Ante Motum in Roblox Studio

Install Rojo 7.7.1 from the [official release](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1), or run `rokit install` from this directory if you use Rokit. Run `rojo plugin install` once and restart Roblox Studio to load the plugin.

From the `roblox` directory, run `rojo serve --address 127.0.0.1`. In Studio, open a new Baseplate and choose Plugins → Rojo → Connect. Use `localhost:34872`. The Explorer should show `ServerScriptService → AnteMotum → Startup`. Press Play and check Output for `Ante Motum server ready`.

Edit Luau under `src` and Rojo will update the open Studio session. Commit and push the project files with Git to record changes on GitHub. Studio edits outside the mapped folder are saved in the place. To import supported Studio changes into project files, see [Rojo Syncback](https://create.roblox.com/docs/projects/rojo/syncback) and review the resulting Git diff before committing.

Run `rojo build --output Ante-Motum.rbxl` to generate a local Studio place. Open the generated file in Studio to inspect it. The generated file is ignored by Git.
