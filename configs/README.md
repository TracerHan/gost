# gost 配置目录

| 文件 | 用途 |
|------|------|
| `gost.schema.template.yml` | 官方字段全集模板（说明书，非业务可运行配置） |
| `gost.plugin.example.yml` | 插件模式：Auther / Hop / Observer + 多出口 |
| `gost.static-multi-egress.example.yml` | 静态链：多本机出口 IP + 固定 socks5 上游 |
| `gost.static-simple.example.yml` | 最简静态：单节点 socks5 |
| `gost.forward-smoke.example.yml` | TCP 转发冒烟测试 |
| `local/` | **真实部署配置**（gitignore，从 example 复制后改） |

## 命名约定

- `*.example.yml`：可入库示例，敏感项已占位
- `schema.template`：字段说明，不是线上配置
- `local/*.yml`：本机/线上真实值，勿提交

## 启动

```bash
# 示例（联调）
./gost -C configs/gost.plugin.example.yml

# 真实部署（先复制）
cp configs/gost.plugin.example.yml configs/local/gost.plugin.yml
# 编辑 configs/local/gost.plugin.yml 后：
GOST_CONF=configs/local/gost.plugin.yml ./gost.sh start
```

`gost.sh` 默认读取 `configs/local/gost.plugin.yml`（不存在时可改用 example 或设 `GOST_CONF`）。
