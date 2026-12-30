.PHONY: test test-nvim lint format

test:
	LUA_PATH="./lua/?.lua;./lua/?/init.lua;;" busted

test-nvim:
	nvim --headless -u NONE -i NONE -l tests/nvim_integration.lua

lint:
	luacheck lua/ tests/

format:
	stylua lua/ tests/
