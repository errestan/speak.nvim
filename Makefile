.PHONY: test lint format

test:
	LUA_PATH="./lua/?.lua;./lua/?/init.lua;;" busted

lint:
	luacheck lua/

format:
	stylua lua/
