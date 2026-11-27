-- menu_theme.lua —— 给 mpv 内置列表菜单（历史记录、稍后再看、轨道、章节等）换配色
--
-- 为什么需要这个脚本：
--   这些列表由 mpv 内置的 select.lua 渲染在内置的 console.lua 里。
--   console.conf 能改字号、圆角、内边距、选中行颜色，
--   但「普通条目的文字色」和「菜单底色」这两项它读的是全局 OSD 属性
--   （osd-color / osd-back-color / osd-outline-color），console.conf 改不到。
--   所以在菜单打开期间临时接管这几个属性，关闭后原样还原。
--
-- 两个关键点（都是实测出来的）：
--   1. 必须同时把 osd-border-style 切成 background-box。
--      否则 console.lua 走描边模式，会把底色当成文字描边来画。
--   2. 改完属性要主动触发一次重绘。console.lua 打开时已经渲染过一帧，
--      不重绘的话第一屏仍是旧配色，要等按键才刷新。
--      它监听 user-data/osc/margins，轻推一下这个属性即可。
--
-- 注：菜单宽度不在这里管，靠 console.conf 的 margin_x 静态限制。
--     试过在这里动态改 osd-margin-x，但 console.lua 在 set_active 之前
--     就已经算完宽度了，之后再改属性不会重算，所以那条路走不通。
--
-- 只在 console / select 真正打开时生效，
-- 平时文件名提示、快进提示等 OSD 完全不受影响。

local mp   = require 'mp'
local opts = require 'mp.options'

local o = {
    enabled    = true,
    text_color = "#FFFFFFFF",   -- 列表条目文字颜色（#AARRGGBB）
    menu_bg    = "#FF0B1330",   -- 菜单底色（#AARRGGBB）
}
opts.read_options(o, 'menu_theme')

local PROPS = { "osd-color", "osd-back-color", "osd-outline-color", "osd-border-style" }

local saved, themed = nil, false

-- 轻推 console.lua 监听的属性，迫使它立刻重绘
local function force_redraw()
    local m = mp.get_property_native("user-data/osc/margins")
    local t, b = 0, 0
    if type(m) == "table" then
        t = m.t or 0
        b = m.b or 0
    end
    mp.set_property_native("user-data/osc/margins", { t = t, b = b })
end

local function apply()
    if themed or not o.enabled then return end
    themed = true

    saved = {}
    for _, p in ipairs(PROPS) do
        saved[p] = mp.get_property(p)
    end

    mp.set_property("osd-color", o.text_color)
    mp.set_property("osd-back-color", o.menu_bg)
    mp.set_property("osd-outline-color", o.menu_bg)
    mp.set_property("osd-border-style", "background-box")

    force_redraw()
end

local function restore()
    if not themed then return end
    themed = false

    if saved then
        for _, p in ipairs(PROPS) do
            if saved[p] then mp.set_property(p, saved[p]) end
        end
    end
    saved = nil

    force_redraw()
end

mp.observe_property("user-data/mpv/console/open", "bool", function(_, open)
    if open then apply() else restore() end
end)
