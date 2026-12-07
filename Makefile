THREADS_BUILD 	?= 8
THREADS 		?= 1

SUFFIX ?=
SUITE ?= vcs/suites/full.json
SUITE_JOBS ?= 128

define tltest_path_with_suffix
$(if $(strip $(SUFFIX)),$1_$(SUFFIX),$1)
endef

TLTEST_BUILD_DIR := $(call tltest_path_with_suffix,./main/build)
TLTEST_VERILATED_DIR := $(call tltest_path_with_suffix,./verilated)
TLTEST_RUN_DIR := $(call tltest_path_with_suffix,./run)
TLTEST_VERILATED_PATH := $(abspath $(TLTEST_VERILATED_DIR))
TLTEST_VERILATED_CMAKE_ARG := -DVERILATED_PATH="$(TLTEST_VERILATED_PATH)"

CMAKE_CXX_COMPILER :=
ifneq ($(origin CXX_COMPILER), undefined)
	CMAKE_CXX_COMPILER := -DCMAKE_CXX_COMPILER=$(CXX_COMPILER)
endif


init:
	git submodule update --init --recursive
	$(MAKE) -C ./dut/XSCache init

FORCE:


tltest-prepare-all:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=ON $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG)

tltest-prepare-dpi:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG)

tltest-prepare-v3:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_V3=ON -DBUILD_DPI=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG)


tltest-prepare-all-coupledL2:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=ON $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache" -DTLTEST_MEMORY=0

tltest-prepare-dpi-coupledL2:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache" -DTLTEST_MEMORY=0

tltest-prepare-v3-coupledL2:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_V3=ON -DBUILD_DPI=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache" -DTLTEST_MEMORY=0


tltest-prepare-all-openLLC:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=ON $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache"

tltest-prepare-dpi-openLLC:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache"

tltest-prepare-v3-openLLC:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_V3=ON -DBUILD_DPI=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache"


tltest-prepare-all-zhujiang:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=ON $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache"

tltest-prepare-dpi-zhujiang:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_DPI=ON -DBUILD_V3=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache"

tltest-prepare-v3-zhujiang:
	cmake ./main -B $(TLTEST_BUILD_DIR) -DBUILD_V3=ON -DBUILD_DPI=OFF $(CMAKE_CXX_COMPILER) $(TLTEST_VERILATED_CMAKE_ARG) \
		-DDUT_PATH="${PWD}/dut/XSCache"


tltest-portgen:
	$(MAKE) -C $(TLTEST_BUILD_DIR) portgen -j$(THREADS_BUILD) -s --always-make

tltest-clean:
	$(MAKE) -C $(TLTEST_BUILD_DIR) clean -s

tltest-config-user:
	@test -d $(TLTEST_BUILD_DIR) || mkdir -p $(TLTEST_BUILD_DIR)
	@cat ./configs/user.tltest.ini
	@echo ""
	@cat ./configs/user.tltest.ini > $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "" >> $(TLTEST_BUILD_DIR)/tltest.ini

tltest-config-coupledL2-test-l2l3: tltest-config-user
	@cat ./configs/coupledL2-test-l2l3.tltest.ini
	@echo ""
	@cat ./configs/coupledL2-test-l2l3.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-coupledL2-test-l2l3" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-coupledL2-test-l2l3l2: tltest-config-user
	@cat ./configs/coupledL2-test-l2l3l2.tltest.ini
	@echo ""
	@cat ./configs/coupledL2-test-l2l3l2.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-coupledL2-test-l2l3l2" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-coupledL2-test-matrix-trace: tltest-config-user
	@cat ./configs/coupledL2-test-matrix-trace.tltest.ini
	@echo ""
	@cat ./configs/coupledL2-test-matrix-trace.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-coupledL2-test-matrix-trace" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-openLLC-test-l2l3: tltest-config-user
	@cat ./configs/openLLC-test-l2l3.tltest.ini
	@echo ""
	@cat ./configs/openLLC-test-l2l3.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-openLLC-test-l2l3" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-openLLC-test-matrix-trace: tltest-config-user
	@cat ./configs/openLLC-test-matrix-trace.tltest.ini
	@echo ""
	@cat ./configs/openLLC-test-matrix-trace.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-openLLC-test-matrix-trace" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-openLLC-test-l2l3l2: tltest-config-user
	@cat ./configs/openLLC-test-l2l3l2.tltest.ini
	@echo ""
	@cat ./configs/openLLC-test-l2l3l2.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-openLLC-test-l2l3l2" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-zhujiang-test-singlecore: tltest-config-user
	@cat ./configs/zhujiang-test-singlecore.tltest.ini
	@echo ""
	@cat ./configs/zhujiang-test-singlecore.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-zhujiang-test-singlecore" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-zhujiang-test-dualcore: tltest-config-user
	@cat ./configs/zhujiang-test-dualcore.tltest.ini
	@echo ""
	@cat ./configs/zhujiang-test-dualcore.tltest.ini >> $(TLTEST_BUILD_DIR)/tltest.ini
	@echo "tltest-config-postbuild: tltest-config-zhujiang-test-dualcore" > $(TLTEST_BUILD_DIR)/Makefile.config

tltest-config-zhujiang-test-l2l3: tltest-config-zhujiang-test-singlecore

tltest-config-zhujiang-test-l2l3l2: tltest-config-zhujiang-test-dualcore

tltest-config-postbuild:

tltest-build-lib:
	$(MAKE) -C $(TLTEST_BUILD_DIR) -j$(THREADS_BUILD) -s

tltest-build:
	$(MAKE) -C $(TLTEST_BUILD_DIR) -j$(THREADS_BUILD) -s
	$(MAKE) -C $(TLTEST_BUILD_DIR) portgen -j$(THREADS_BUILD) -s --always-make

tltest-build-all-coupledL2: tltest-prepare-all-coupledL2 tltest-build

tltest-build-dpi-coupledL2: tltest-prepare-dpi-coupledL2 tltest-build-lib

tltest-build-v3-coupledL2: tltest-prepare-v3-coupledL2 tltest-build

tltest-build-all-openLLC: tltest-prepare-all-openLLC tltest-build

tltest-build-dpi-openLLC: tltest-prepare-dpi-openLLC tltest-build-lib

tltest-build-v3-openLLC: tltest-prepare-v3-openLLC tltest-build

tltest-build-all-zhujiang: tltest-prepare-all-zhujiang tltest-build

tltest-build-dpi-zhujiang: tltest-prepare-dpi-zhujiang tltest-build-lib

tltest-build-v3-zhujiang: tltest-prepare-v3-zhujiang tltest-build


compile:
	$(MAKE) -C ./dut/XSCache compile

coupledL2-verilog-test-top-l2l3:
	$(MAKE) -C ./dut/XSCache gen-test-top-chi SYSTEM=CHIL2 NUM_CORE=1 NUM_TL_UL=0

coupledL2-verilog-test-top-l2l3l2:
	$(MAKE) -C ./dut/XSCache gen-test-top-chi SYSTEM=CHIL2 NUM_CORE=2 NUM_TL_UL=0

openLLC-verilog-test-top-matrix:
	$(MAKE) -C ./dut/XSCache test-top-matrix

coupledL2-verilog-clean:
	$(MAKE) -C ./dut/XSCache clean

openLLC-verilog-test-top-l2l3:
	$(MAKE) -C ./dut/XSCache test-top-l2l3-openllc

openLLC-verilog-test-top-l2l3l2:
	$(MAKE) -C ./dut/XSCache test-top-l2l3l2-openllc

openLLC-verilog-clean:
	$(MAKE) -C ./dut/XSCache clean

zhujiang-verilog-test-top-singlecore:
	$(MAKE) -C ./dut/XSCache test-top-zhujiang-singlecore

zhujiang-verilog-test-top-dualcore:
	$(MAKE) -C ./dut/XSCache test-top-zhujiang-dualcore

zhujiang-verilog-test-top-l2l3: zhujiang-verilog-test-top-singlecore

zhujiang-verilog-test-top-l2l3l2: zhujiang-verilog-test-top-dualcore

zhujiang-verilog-clean:
	$(MAKE) -C ./dut/XSCache clean


VERILATOR := ~/.local/bin/verilator-5.020
COUPLEDL2_ALL_V_FILES = $(shell find ./dut/XSCache/build/coupledl2 -type f -name '*.*v' | sort)
COUPLEDL2_VERILATOR_INC_DIRS = $(shell find ./dut/XSCache/build/coupledl2 -type d | sort)
COUPLEDL2_VERILATOR_INC = $(addprefix -I,$(COUPLEDL2_VERILATOR_INC_DIRS))
VERILATOR_COMMON_ARGS_COUPLEDL2 = $(COUPLEDL2_ALL_V_FILES) \
		$(COUPLEDL2_VERILATOR_INC) \
		--Mdir $(TLTEST_VERILATED_DIR) \
		-O3 \
		--trace-fst \
		--top TestTop \
		--build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) \
		-DSIM_TOP_MODULE_NAME=TestTop \
		-Wno-fatal
OPENLLC_ALL_V_FILES = $(shell find ./dut/XSCache/build/openllc -type f -name '*.*v' | sort)
OPENLLC_VERILATOR_INC_DIRS = $(shell find ./dut/XSCache/build/openllc -type d | sort)
OPENLLC_VERILATOR_INC = $(addprefix -I,$(OPENLLC_VERILATOR_INC_DIRS))
VERILATOR_COMMON_ARGS_OPENLLC = $(OPENLLC_ALL_V_FILES) \
		$(OPENLLC_VERILATOR_INC) \
		--Mdir $(TLTEST_VERILATED_DIR) \
		-O3 \
		--trace-fst \
		--top TestTop \
		--build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) \
		-DSIM_TOP_MODULE_NAME=TestTop \
		-Wno-fatal
VERILATOR_COMMON_ARGS_ZHUJIANG_SINGLECORE := ./dut/XSCache/build/zj_singlecore/*.*v \
		--Mdir $(TLTEST_VERILATED_DIR) \
		-O3 \
		--trace-fst \
		--top TestTop \
		--build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) \
		-DSIM_TOP_MODULE_NAME=TestTop \
		-Wno-fatal
VERILATOR_COMMON_ARGS_ZHUJIANG_DUALCORE := ./dut/XSCache/build/zj_dualcore/*.*v \
		--Mdir $(TLTEST_VERILATED_DIR) \
		-O3 \
		--trace-fst \
		--top TestTop \
		--build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) \
		-DSIM_TOP_MODULE_NAME=TestTop \
		-Wno-fatal

coupledL2-verilate-cc:
	rm -rf $(TLTEST_VERILATED_DIR)
	mkdir -p $(TLTEST_VERILATED_DIR)
	$(VERILATOR) $(VERILATOR_COMMON_ARGS_COUPLEDL2) --cc

coupledL2-verilate-build:
	$(VERILATOR) $(VERILATOR_COMMON_ARGS_COUPLEDL2) --cc --exe --build -o tltest_v3lt \
		libtltest_v3lt.a \
		-LDFLAGS "-lsqlite3 -ldl" -CFLAGS "-rdynamic"

coupledL2-verilate:
	rm -rf $(TLTEST_VERILATED_DIR)
	mkdir -p $(TLTEST_VERILATED_DIR)
	$(VERILATOR) --trace-fst --cc --build --lib-create vltdut --Mdir $(TLTEST_VERILATED_DIR) $(COUPLEDL2_ALL_V_FILES) $(COUPLEDL2_VERILATOR_INC) -Wno-fatal \
		--top TestTop --build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) --threads $(THREADS) -DSIM_TOP_MODULE_NAME=TestTop

coupledL2-verilate-clean:
	rm -rf $(TLTEST_VERILATED_DIR)

openLLC-verilate-cc:
	rm -rf $(TLTEST_VERILATED_DIR)
	mkdir -p $(TLTEST_VERILATED_DIR)
	$(VERILATOR) $(VERILATOR_COMMON_ARGS_OPENLLC) --cc

openLLC-verilate-build:
	$(VERILATOR) $(VERILATOR_COMMON_ARGS_OPENLLC) --cc --exe --build -o tltest_v3lt \
		lbtltest_v3lt.a \
		-LDFLAGS "-lsqlite3 -ldl" -CFLAGS "-rdynamic"

openLLC-verilate:
	rm -rf $(TLTEST_VERILATED_DIR)
	mkdir -p $(TLTEST_VERILATED_DIR)
	$(VERILATOR) --trace-fst --cc --build --lib-create vltdut --Mdir $(TLTEST_VERILATED_DIR) $(OPENLLC_ALL_V_FILES) $(OPENLLC_VERILATOR_INC) -Wno-fatal \
		--top TestTop --build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) -DSIM_TOP_MODULE_NAME=TestTop

openLLC-verilate-clean:
	rm -rf $(TLTEST_VERILATED_DIR)

zhujiang-verilate-singlecore:
	rm -rf $(TLTEST_VERILATED_DIR)
	mkdir -p $(TLTEST_VERILATED_DIR)
	$(VERILATOR) --trace-fst --cc --build --lib-create vltdut --Mdir $(TLTEST_VERILATED_DIR) ./dut/XSCache/build/zj_singlecore/*.*v -Wno-fatal \
		--top TestTop --build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) -DSIM_TOP_MODULE_NAME=TestTop

zhujiang-verilate-dualcore:
	rm -rf $(TLTEST_VERILATED_DIR)
	mkdir -p $(TLTEST_VERILATED_DIR)
	$(VERILATOR) --trace-fst --cc --build --lib-create vltdut --Mdir $(TLTEST_VERILATED_DIR) ./dut/XSCache/build/zj_dualcore/*.*v -Wno-fatal \
		--top TestTop --build-jobs $(THREADS_BUILD) --verilate-jobs $(THREADS_BUILD) -DSIM_TOP_MODULE_NAME=TestTop

zhujiang-verilate-l2l3: zhujiang-verilate-singlecore

zhujiang-verilate-l2l3l2: zhujiang-verilate-dualcore

zhujiang-verilate-clean:
	rm -rf $(TLTEST_VERILATED_DIR)


coupledL2-test-l2l3: compile coupledL2-verilog-test-top-l2l3 coupledL2-verilate \
					 tltest-config-coupledL2-test-l2l3 tltest-build-all-coupledL2

coupledL2-test-l2l3-v3: compile coupledL2-verilog-test-top-l2l3 coupledL2-verilate \
					    tltest-config-coupledL2-test-l2l3 tltest-build-v3-coupledL2

coupledL2-test-l2l3-dpi: compile coupledL2-verilog-test-top-l2l3 coupledL2-verilate \
						 tltest-config-coupledL2-test-l2l3 tltest-build-dpi-coupledL2


coupledL2-test-l2l3l2: compile coupledL2-verilog-test-top-l2l3l2 coupledL2-verilate \
					   tltest-config-coupledL2-test-l2l3l2 tltest-build-all-coupledL2

coupledL2-test-l2l3l2-v3: compile coupledL2-verilog-test-top-l2l3l2 coupledL2-verilate \
						  tltest-config-coupledL2-test-l2l3l2 tltest-build-v3-coupledL2

coupledL2-test-l2l3l2-dpi: compile coupledL2-verilog-test-top-l2l3l2 coupledL2-verilate \
						   tltest-config-coupledL2-test-l2l3l2 tltest-build-dpi-coupledL2


openLLC-test-l2l3: compile openLLC-verilog-test-top-l2l3 openLLC-verilate \
				   tltest-config-openLLC-test-l2l3 tltest-build-all-openLLC

openLLC-test-l2l3-v3: compile openLLC-verilog-test-top-l2l3 openLLC-verilate \
				      tltest-config-openLLC-test-l2l3 tltest-build-v3-openLLC

openLLC-test-l2l3-dpi: compile openLLC-verilog-test-top-l2l3 openLLC-verilate \
				       tltest-config-openLLC-test-l2l3 tltest-build-dpi-openLLC


openLLC-test-l2l3l2: compile openLLC-verilog-test-top-l2l3l2 openLLC-verilate \
				     tltest-config-openLLC-test-l2l3l2 tltest-build-all-openLLC

openLLC-test-l2l3l2-v3: compile openLLC-verilog-test-top-l2l3l2 openLLC-verilate \
				        tltest-config-openLLC-test-l2l3l2 tltest-build-v3-openLLC

openLLC-test-l2l3l2-dpi: compile openLLC-verilog-test-top-l2l3l2 openLLC-verilate \
				         tltest-config-openLLC-test-l2l3l2 tltest-build-dpi-openLLC


zhujiang-test-singlecore: compile zhujiang-verilog-test-top-singlecore zhujiang-verilate-singlecore \
						 tltest-config-zhujiang-test-singlecore tltest-build-all-zhujiang

zhujiang-test-singlecore-v3: compile zhujiang-verilog-test-top-singlecore zhujiang-verilate-singlecore \
						    tltest-config-zhujiang-test-singlecore tltest-build-v3-zhujiang

zhujiang-test-singlecore-dpi: compile zhujiang-verilog-test-top-singlecore zhujiang-verilate-singlecore \
						     tltest-config-zhujiang-test-singlecore tltest-build-dpi-zhujiang

zhujiang-test-dualcore: compile zhujiang-verilog-test-top-dualcore zhujiang-verilate-dualcore \
					   tltest-config-zhujiang-test-dualcore tltest-build-all-zhujiang

zhujiang-test-dualcore-v3: compile zhujiang-verilog-test-top-dualcore zhujiang-verilate-dualcore \
					      tltest-config-zhujiang-test-dualcore tltest-build-v3-zhujiang

zhujiang-test-dualcore-dpi: compile zhujiang-verilog-test-top-dualcore zhujiang-verilate-dualcore \
					       tltest-config-zhujiang-test-dualcore tltest-build-dpi-zhujiang

zhujiang-test-l2l3: zhujiang-test-singlecore

zhujiang-test-l2l3l2: zhujiang-test-dualcore


-include $(TLTEST_BUILD_DIR)/Makefile.config

run: FORCE tltest-config-postbuild
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_coupledL2-test-l2l3: FORCE tltest-config-coupledL2-test-l2l3
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_coupledL2-test-l2l3l2: FORCE tltest-config-coupledL2-test-l2l3l2
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_coupledL2-test-matrix-trace: FORCE tltest-config-coupledL2-test-matrix-trace
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_openLLC-test-l2l3: FORCE tltest-config-openLLC-test-l2l3
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_openLLC-test-matrix-trace: FORCE tltest-config-openLLC-test-matrix-trace
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_openLLC-test-l2l3l2: FORCE tltest-config-openLLC-test-l2l3l2
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_zhujiang-test-singlecore: FORCE tltest-config-zhujiang-test-singlecore
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_zhujiang-test-dualcore: FORCE tltest-config-zhujiang-test-dualcore
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)

run_zhujiang-test-l2l3: run_zhujiang-test-singlecore

run_zhujiang-test-l2l3l2: run_zhujiang-test-dualcore


run-with-portgen: FORCE tltest-config-postbuild tltest-portgen
	@rm -rf $(TLTEST_RUN_DIR)
	@mkdir -p $(TLTEST_RUN_DIR)
	@cp $(TLTEST_BUILD_DIR)/tltest_v3lt $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest_portgen.so $(TLTEST_RUN_DIR)/
	@cp $(TLTEST_BUILD_DIR)/tltest.ini $(TLTEST_RUN_DIR)/
	@bash ./scripts/run_v3lt.sh $(TLTEST_RUN_DIR)


clean: coupledL2-verilate-clean coupledL2-verilog-clean openLLC-verilate-clean openLLC-verilog-clean zhujiang-verilate-clean zhujiang-verilog-clean
	rm -rf ./main/build ./main/build_*
	rm -rf ./verilated ./verilated_*
	rm -rf ./run ./run_*
	mkdir -p $(TLTEST_BUILD_DIR)


# Requires VCS locally (VCS_HOME) and a license (LM_LICENSE_FILE); see vcs/scripts/run_vcs.sh.
# The matrix-trace TestTop (openLLC build dir) with the port counts of
# configs/coupledL2-test-matrix-trace.tltest.ini (core=1 tl_c=1 tl_ul=0 tl_m=1).
matrix-trace-vcs:
	$(MAKE) -C ./dut/XSCache test-top-matrix NUM_CORE=1 NUM_SLICE=1
	$(MAKE) tltest-config-coupledL2-test-matrix-trace tltest-build-dpi-openLLC

vcs-setup:
	$(MAKE) -C ./dut/XSCache test-top-matrix NUM_CORE=1 NUM_SLICE=1
	$(MAKE) tltest-config-openLLC-test-matrix-trace
	$(MAKE) tltest-build-dpi-openLLC
	rm -rf ./build_vcs

vcs-build:
	bash ./vcs/scripts/run_vcs.sh build

vcs-run:
	bash ./vcs/scripts/run_vcs.sh run

vcs-coverage:
	bash ./vcs/scripts/run_vcs.sh coverage $(TRACE)

vcs-coverage-fuzz: export NAME := $(NAME)
vcs-coverage-fuzz: export INI := $(INI)
vcs-coverage-fuzz:
	bash ./vcs/scripts/run_vcs.sh coverage-fuzz "$$NAME" "$$INI"

vcs-coverage-case: export NAME := $(NAME)
vcs-coverage-case: export INI := $(INI)
vcs-coverage-case: export TRACE_FILE := $(TRACE_FILE)
vcs-coverage-case:
	bash ./vcs/scripts/run_vcs.sh coverage-case "$$NAME" "$$INI" "$$TRACE_FILE"

vcs-coverage-suite: export SUITE := $(SUITE)
vcs-coverage-suite: export SUITE_JOBS := $(SUITE_JOBS)
vcs-coverage-suite:
	python3 ./vcs/scripts/run_coverage_suite.py "$$SUITE" --jobs "$$SUITE_JOBS"

# Prepare L2SN RTL, tl-test DPI, and CHI SN DPI without disturbing openLLC caches.
# Invoke through run_vcs_remote.sh from a client host.
vcs-l2sn-setup:
	cd ./dut/XSCache && mill -i XSCache.testtop.openllc.runMain \
		xscache.openLLC.TestTopMatrixL2SN --core 1 --bank 1 \
		--prefetch-receiver 1 --chiseldb 1 --tllog 1 --target-dir build/l2sn \
		--target systemverilog --split-verilog
	$(MAKE) tltest-build-dpi-openLLC
	bash ./vcs/scripts/build_chisn_dpi.sh
	rm -rf ./build_vcs/l2sn

# Reuse the standard coverage-suite runner with the L2SN DUT/testbench and an
# isolated simulator cache. Invoke through run_vcs_remote.sh from a client host.
L2SN_REBUILD ?= 0
L2SN_EXCLUSIONS ?= vcs/config/exclusions/l2sn_exclusions.list
vcs-l2sn-coverage-suite: export TLTEST_VCS_TB := $(CURDIR)/vcs/tb/vcs_tb_l2sn.sv
vcs-l2sn-coverage-suite: export TLTEST_RTL_DIR := $(CURDIR)/dut/XSCache/build/l2sn
vcs-l2sn-coverage-suite: export TLTEST_VCS_EXTRA_DPI_LIBS := $(CURDIR)/build_vcs/dpi/libchisn_dpi.so
vcs-l2sn-coverage-suite: export TLTEST_VCS_BUILD_DIR := $(CURDIR)/build_vcs/l2sn
vcs-l2sn-coverage-suite: export TLTEST_VCS_REBUILD := $(L2SN_REBUILD)
vcs-l2sn-coverage-suite: export TLTEST_VCS_EXCLUSIONS := $(L2SN_EXCLUSIONS)
vcs-l2sn-coverage-suite:
	bash ./vcs/scripts/build_chisn_dpi.sh
	$(MAKE) vcs-coverage-suite

vcs-coverage-prepare:
	bash ./vcs/scripts/run_vcs.sh coverage-prepare

vcs-coverage-merge:
	bash ./vcs/scripts/run_vcs.sh coverage-merge
