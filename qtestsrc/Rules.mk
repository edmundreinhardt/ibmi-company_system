###############################################################################
# Rules.mk for qtestsrc - RPGUnit Test Build Rules
#
# This file defines build rules for compiling RPGUnit test service programs
# from SQLRPGLE test source files using the RUCRTRPG command.
#
# Configuration:
# - References testing.json for RUCRTRPG parameters
# - Target CCSID: 37 (US English EBCDIC)
# - Debug View: *SOURCE (source-level debugging)
# - Compile Option: *EVENTF (event file generation)
#
# Test Modules:
# - empdett.test.sqlrpgle: Tests for empdet service module
#
# Dependencies:
# - APP.BNDDIR: Binding directory containing EMPDET service program
# - EMPLOYEE.FILE: Employee table
# - DEPARTMENT.FILE: Department table
# - RPGUnit framework installed on IBM i system
#
# Usage:
#   makei compile -f qtestsrc/empdett.test.sqlrpgle
#   makei test
#
###############################################################################

# Test service program dependencies
# Format: TESTPGM.SRVPGM: test-source dependencies...

# Employee Detail Module Tests
# Tests getEmployeeDetail and getDeptDetail procedures
TEMPDET.SRVPGM: empdet.test.sqlrpgle EMPDET.SRVPGM EMPLOYEE.FILE DEPARTMENT.FILE

# Additional test programs can be added here following the same pattern:
# TESTNAME.SRVPGM: testname.test.sqlrpgle DEPENDENCIES...

# Made with Bob
