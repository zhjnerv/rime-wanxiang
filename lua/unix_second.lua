-- 本地扩展：自然码编码 uijmio 在候选列表中插入当前 Unix 秒时间戳。
-- 用过滤器而非翻译器：候选位置由配置固定，不受词频权重排序影响，
-- 也不改 segment tag，因此不触发 shijian 特殊模式。

local M = {}

local TRIGGER = "uijmio"
local DEFAULT_POSITION = 2
local COMMENT = "〔Unix秒〕"

function M.init(env)
    local config = env.engine.schema.config
    local position = config:get_int("unix_second/position")

    if position and position >= 1 then
        env.unix_second_position = position
    else
        env.unix_second_position = DEFAULT_POSITION
    end
end

function M.fini(env)
    env.unix_second_position = nil
end

function M.func(input, env)
    local context = env.engine.context
    local code = context.input or ""
    local seg = context.composition and context.composition:back() or nil

    -- 只在整段编码恰好是 uijmio 时生效，避免只覆盖尾段造成候选错位。
    if code ~= TRIGGER or not seg or seg.start ~= 0 or seg._end ~= #code then
        for cand in input:iter() do
            yield(cand)
        end
        return
    end

    local position = env.unix_second_position or DEFAULT_POSITION
    local emitted = 0
    local inserted = false

    for cand in input:iter() do
        -- 插到指定位置之前；emitted 等于已输出的普通候选数。
        if not inserted and emitted >= position - 1 then
            yield(Candidate("shijian", seg.start, seg._end, tostring(os.time()), COMMENT))
            inserted = true
        end

        yield(cand)
        emitted = emitted + 1
    end

    -- 上游没有任何候选时（例如词库缺词），仍能单独给出时间戳。
    if not inserted then
        yield(Candidate("shijian", seg.start, seg._end, tostring(os.time()), COMMENT))
    end
end

return M
