package io.mpilipov.creditdecision;

import org.springframework.boot.SpringApplication;

public class TestCreditdecisionApplication {

	public static void main(String[] args) {
		SpringApplication.from(CreditdecisionApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
