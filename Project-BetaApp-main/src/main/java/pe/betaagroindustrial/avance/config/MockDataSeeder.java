package pe.betaagroindustrial.avance.config;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;

@Slf4j
@Component
@ConditionalOnProperty(prefix = "app.seed", name = "mock-data", havingValue = "true")
@RequiredArgsConstructor
public class MockDataSeeder implements ApplicationRunner {

    private static final String SCRIPT = "seed/mock-data.sql";

    private final JdbcTemplate jdbcTemplate;

    @Override
    public void run(ApplicationArguments args) throws IOException {
        String sql;
        try (InputStream in = new ClassPathResource(SCRIPT).getInputStream()) {
            sql = new String(in.readAllBytes(), StandardCharsets.UTF_8);
        }
        jdbcTemplate.execute(sql);
        log.warn("Mock data enabled (app.seed.mock-data=true). Demo users: *@demo.betaagroindustrial.pe");
    }
}
