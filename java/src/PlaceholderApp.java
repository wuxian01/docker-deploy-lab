// =============================================================================
// 文件：PlaceholderApp.java
// 存放路径：java/src/PlaceholderApp.java
//
// 作用：Jar 包"占位程序"，仅用于演示 Java 容器可以正常启动并通过健康检查，
//       不包含任何业务逻辑。实际项目中用你们自己的业务 Jar 包替换即可。
// 生成 Jar：由本文件预先编译为 java/app/app.jar，生成命令见教学文档第六节
// =============================================================================

import com.sun.net.httpserver.HttpServer;          // JDK 自带的轻量 HTTP 服务，无需任何第三方依赖
import java.net.InetSocketAddress;                // IP + 端口的封装对象
import java.nio.charset.StandardCharsets;          // 指定响应的字符编码为 UTF-8

/**
 * 占位程序：在 8080 端口启动一个 HTTP 服务，提供两个地址：
 *   /health  → 供 Docker 健康检查使用，固定返回 OK
 *   /        → 展示容器中读取到的环境变量，用于验证配置注入是否正确
 */
public class PlaceholderApp {

    public static void main(String[] args) throws Exception {
        // 读取环境变量 APP_PORT，未设置时默认 8080
        int port = Integer.parseInt(System.getenv().getOrDefault("APP_PORT", "8080"));

        // 在 0.0.0.0 上监听指定端口。
        // 注意：容器内必须监听 0.0.0.0 而不是 127.0.0.1，否则宿主机无法访问。
        HttpServer server = HttpServer.create(new InetSocketAddress("0.0.0.0", port), 0);

        // /health：健康检查接口，返回 200 状态码
        server.createContext("/health", exchange -> {
            byte[] body = "OK".getBytes(StandardCharsets.UTF_8);
            exchange.sendResponseHeaders(200, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });

        // /：把容器内的环境变量拼成文本返回，便于观察 Compose 注入的配置
        server.createContext("/", exchange -> {
            StringBuilder text = new StringBuilder("Java placeholder service is running.\n\nEnvironment:\n");
            // 只展示与依赖组件相关的几个变量
            for (String name : new String[]{"JAVA_OPTS", "MYSQL_HOST", "MYSQL_PORT", "MYSQL_DATABASE",
                    "REDIS_HOST", "KAFKA_BOOTSTRAP_SERVERS", "CLICKHOUSE_HOST", "FLINK_REST_ADDRESS"}) {
                text.append(name).append(" = ").append(System.getenv(name)).append('\n');
            }
            byte[] body = text.toString().getBytes(StandardCharsets.UTF_8);
            exchange.sendResponseHeaders(200, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });

        // 启动监听（start 后立即返回，HTTP 处理在线程池中异步进行）
        server.start();
        System.out.println("PlaceholderApp started, listening on port " + port);
    }
}
