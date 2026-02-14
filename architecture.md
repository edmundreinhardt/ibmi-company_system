# IBM i Company System - Architecture Documentation

## Overview

The Company System is an IBM i (AS/400) application for managing departments and employees. It demonstrates traditional IBM i development patterns using SQLRPGLE, DDS display files, and DB2 for i database tables.

## Technology Stack

- **Language**: ILE RPG (SQLRPGLE) - IBM i's modern RPG with embedded SQL
- **Database**: DB2 for i (SQL tables)
- **UI**: DDS Display Files (5250 green screen)
- **Build Tools**: GNU Make, ibmi-bob, ARCAD Builder
- **Version Control**: Git

## Database Design

```mermaid
erDiagram
    DEPARTMENT ||--o{ EMPLOYEE : "employs"
    DEPARTMENT ||--o{ DEPARTMENT : "administers"
    
    DEPARTMENT {
        CHAR3 DEPTNO PK "Department Number"
        VARCHAR36 DEPTNAME "Department Name"
        CHAR6 MGRNO "Manager Number"
        CHAR3 ADMRDEPT FK "Administering Department"
        CHAR16 LOCATION "Location"
    }
    
    EMPLOYEE {
        CHAR6 EMPNO PK "Employee Number"
        VARCHAR12 FIRSTNME "First Name"
        CHAR1 MIDINIT "Middle Initial"
        VARCHAR15 LASTNAME "Last Name"
        CHAR3 WORKDEPT FK "Work Department"
        CHAR4 PHONENO "Phone Number"
        DATE HIREDATE "Hire Date"
        CHAR8 JOB "Job Title"
        SMALLINT EDLEVEL "Education Level"
        CHAR1 SEX "Gender"
        DATE BIRTHDATE "Birth Date"
        DECIMAL9_2 SALARY "Salary"
        DECIMAL9_2 BONUS "Bonus"
        DECIMAL9_2 COMM "Commission"
    }
```

### Database Constraints

- **Primary Keys**: DEPTNO (DEPARTMENT), EMPNO (EMPLOYEE)
- **Foreign Keys**: 
  - DEPARTMENT.ADMRDEPT → DEPARTMENT.DEPTNO (CASCADE DELETE)
  - Circular references removed for simplicity (DEPARTMENT.MGRNO, EMPLOYEE.WORKDEPT)
- **Check Constraints**: PHONENO must be between '0000' and '9998'

## Application Architecture

```mermaid
graph TB
    subgraph "Presentation Layer"
        DEPTS_UI[depts.dspf<br/>Department List]
        EMPS_UI[emps.dspf<br/>Employee List]
        NEMP_UI[nemp.dspf<br/>New Employee Form]
    end
    
    subgraph "Business Logic Layer"
        DEPTS_PGM[depts.pgm.sqlrpgle<br/>Department Controller]
        EMPS_PGM[employees.pgm.sqlrpgle<br/>Employee Controller]
        NEMP_PGM[newemp.pgm.sqlrpgle<br/>New Employee Controller]
        EMPDET_MOD[empdet.sqlrpgle<br/>Service Module<br/>NOMAIN]
    end
    
    subgraph "Data Layer"
        DEPT_TBL[(DEPARTMENT<br/>Table)]
        EMP_TBL[(EMPLOYEE<br/>Table)]
        POPDEPT[popdept.sqlprc<br/>Populate Departments]
        POPEMP[popemp.sqlprc<br/>Populate Employees]
    end
    
    DEPTS_UI --> DEPTS_PGM
    EMPS_UI --> EMPS_PGM
    NEMP_UI --> NEMP_PGM
    
    DEPTS_PGM --> EMPS_PGM
    DEPTS_PGM --> NEMP_PGM
    EMPS_PGM --> EMPDET_MOD
    
    DEPTS_PGM --> DEPT_TBL
    EMPS_PGM --> EMP_TBL
    NEMP_PGM --> EMP_TBL
    EMPDET_MOD --> DEPT_TBL
    EMPDET_MOD --> EMP_TBL
    
    POPDEPT -.-> DEPT_TBL
    POPEMP -.-> EMP_TBL
    
    style EMPDET_MOD fill:#e1f5ff
    style POPDEPT fill:#fff4e1
    style POPEMP fill:#fff4e1
```

## User Interface Flow

```mermaid
stateDiagram-v2
    [*] --> DepartmentList: Start Application
    
    DepartmentList: Department List Screen
    EmployeeList: Employee List Screen
    NewEmployee: New Employee Form
    
    DepartmentList --> EmployeeList: Option 5 (View)
    DepartmentList --> NewEmployee: Option 8 (New)
    DepartmentList --> [*]: F3 (Exit)
    
    EmployeeList --> DepartmentList: F12 (Back)
    EmployeeList --> EmployeeList: Option 5 (Display)
    
    NewEmployee --> DepartmentList: F12 (Cancel)
    NewEmployee --> DepartmentList: Enter (Save & Exit)
    
    note right of DepartmentList
        Shows all departments
        User can select:
        - 5 = View employees
        - 8 = Add new employee
    end note
    
    note right of EmployeeList
        Shows employees by department
        Displays total salaries
        User can select:
        - 5 = Display employee details
    end note
    
    note right of NewEmployee
        Form validation:
        - Required fields
        - Numeric validation
        - Auto-generates employee ID
    end note
```

## Design Patterns

```mermaid
graph TB
    subgraph "MVC Pattern (IBM i Style)"
        MODEL[Model<br/>SQL Tables + Service Module]
        VIEW[View<br/>DDS Display Files]
        CONTROLLER[Controller<br/>SQLRPGLE Programs]
        
        CONTROLLER --> MODEL
        CONTROLLER --> VIEW
        VIEW -.User Input.-> CONTROLLER
    end
    
    subgraph "Service Layer Pattern"
        EMPDET[empdet.sqlrpgle<br/>NOMAIN Module]
        GETEMPDET[getEmployeeDetail<br/>Exported Procedure]
        GETDEPTDET[getDeptDetail<br/>Exported Procedure]
        
        EMPDET --> GETEMPDET
        EMPDET --> GETDEPTDET
    end
    
    subgraph "Subfile Pattern (List Processing)"
        LOAD[LoadSubfile<br/>Procedure]
        CLEAR[ClearSubfile<br/>Procedure]
        HANDLE[HandleInputs<br/>Procedure]
        
        CLEAR --> LOAD
        LOAD --> HANDLE
    end
    
    subgraph "Data Access Pattern"
        CURSOR[SQL Cursor]
        FETCH[Fetch Loop]
        EXEC[Embedded SQL]
        
        CURSOR --> FETCH
        FETCH --> EXEC
    end
    
    style EMPDET fill:#e1f5ff
    style MODEL fill:#ffe1e1
    style VIEW fill:#e1ffe1
    style CONTROLLER fill:#fff4e1
```

### Pattern Details

#### 1. **MVC Pattern (IBM i Adaptation)**
- **Model**: SQL tables + service module (empdet.sqlrpgle)
- **View**: DDS display files with subfiles
- **Controller**: SQLRPGLE programs handling business logic

#### 2. **Service Layer Pattern**
- **empdet.sqlrpgle**: NOMAIN module with exported procedures
- Provides reusable business logic for employee/department details
- Encapsulates complex SQL queries
- Used via binding directory (app.bnddir)

#### 3. **Subfile Pattern**
- Standard IBM i pattern for list processing
- Three-phase approach:
  1. **ClearSubfile**: Reset display
  2. **LoadSubfile**: Populate from database
  3. **HandleInputs**: Process user selections

#### 4. **Cursor-Based Data Access**
- SQL cursors for efficient data retrieval
- FETCH loops for processing result sets
- Proper cursor lifecycle (DECLARE → OPEN → FETCH → CLOSE)

#### 5. **Procedural Decomposition**
- Programs organized into focused procedures
- Clear separation of concerns
- Reusable validation logic (GetError in newemp)

## Component Details

### Programs

| Program | Type | Purpose |
|---------|------|---------|
| **depts.pgm.sqlrpgle** | Interactive | Main department list controller |
| **employees.pgm.sqlrpgle** | Interactive | Employee list by department |
| **newemp.pgm.sqlrpgle** | Interactive | New employee entry form |
| **empdet.sqlrpgle** | Service Module | Reusable business logic (NOMAIN) |

### Display Files

| Display File | Records | Purpose |
|--------------|---------|---------|
| **depts.dspf** | SFLDTA, SFLCTL, FOOTER_FMT | Department subfile list |
| **emps.dspf** | SFLDTA, SFLCTL, FOOTER_FMT | Employee subfile list |
| **nemp.dspf** | HEADER_FMT, DETAIL | New employee entry form |

### Database Objects

| Object | Type | Purpose |
|--------|------|---------|
| **department.table** | SQL Table | Department master data |
| **employee.table** | SQL Table | Employee master data |
| **popdept.sqlprc** | Stored Procedure | Populate sample departments |
| **popemp.sqlprc** | Stored Procedure | Populate sample employees |

## Build System

```mermaid
graph LR
    subgraph "Source Files"
        SQL[qsqlsrc/*.table<br/>qsqlsrc/*.sqlprc]
        DDS[qddssrc/*.dspf]
        RPG[qrpglesrc/*.sqlrpgle]
        INC[qrpgleref/*.rpgleinc]
    end
    
    subgraph "Build Tools"
        MAKE[GNU Make]
        BOB[ibmi-bob]
        ARCAD[ARCAD Builder]
    end
    
    subgraph "Output Library"
        LIB[CMPSYS Library]
        TABLES[(Tables)]
        PROCS[(Procedures)]
        DSPFS[Display Files]
        PGMS[Programs]
        SRVPGMS[Service Programs]
    end
    
    SQL --> MAKE
    DDS --> MAKE
    RPG --> MAKE
    INC --> MAKE
    
    MAKE --> BOB
    BOB --> LIB
    
    LIB --> TABLES
    LIB --> PROCS
    LIB --> DSPFS
    LIB --> PGMS
    LIB --> SRVPGMS
```

### Build Process

1. **Source Organization**: Organized by type (qsqlsrc, qddssrc, qrpglesrc)
2. **Rules.mk**: Modular makefiles for each source type
3. **Dependencies**: Managed through binding directories and includes
4. **Build Commands**:
   - `makei build` - Full project build
   - `makei compile -f {files}` - Selective compilation

## Data Flow

```mermaid
sequenceDiagram
    participant User
    participant DEPTS as depts.pgm
    participant EMPS as employees.pgm
    participant EMPDET as empdet module
    participant DB as Database
    
    User->>DEPTS: Start Application
    DEPTS->>DB: SELECT * FROM DEPARTMENT
    DB-->>DEPTS: Department List
    DEPTS->>User: Display Subfile
    
    User->>DEPTS: Select Option 5 (View)
    DEPTS->>EMPS: Call with DEPTNO
    EMPS->>DB: SELECT * FROM EMPLOYEE WHERE WORKDEPT=?
    DB-->>EMPS: Employee List
    EMPS->>EMPDET: getDeptDetail(DEPTNO)
    EMPDET->>DB: SELECT with SUM(salary+bonus+comm)
    DB-->>EMPDET: Department Details
    EMPDET-->>EMPS: Return Details
    EMPS->>User: Display Employee Subfile
    
    User->>EMPS: F12 (Back)
    EMPS-->>DEPTS: Return
    DEPTS->>User: Display Department List
```

## Modernization Suggestions

### 1. **Architecture Modernization**

#### Move to Modern UI
```mermaid
graph TB
    subgraph "Current (5250)"
        DDS[DDS Display Files]
        RPGLE[SQLRPGLE Programs]
    end
    
    subgraph "Modernized (Web/Mobile)"
        WEB[Web Frontend<br/>React/Angular/Vue]
        API[REST API Layer<br/>Node.js/Python/Java]
        RPGLE2[SQLRPGLE Business Logic]
        DB[(DB2 for i)]
    end
    
    DDS -.Migrate.-> WEB
    RPGLE -.Refactor.-> API
    RPGLE -.Reuse.-> RPGLE2
    API --> RPGLE2
    RPGLE2 --> DB
    
    style WEB fill:#e1ffe1
    style API fill:#ffe1e1
```

**Benefits**:
- Modern user experience
- Mobile accessibility
- Better integration capabilities
- Easier to maintain and extend

#### Implementation Approach:
1. **Phase 1**: Create REST API layer exposing existing business logic
2. **Phase 2**: Develop web frontend consuming APIs
3. **Phase 3**: Gradually migrate business logic to service programs
4. **Phase 4**: Retire DDS display files

### 2. **Database Modernization**

#### Current Issues:
- Circular foreign key references removed (limiting referential integrity)
- No audit trails
- Limited data validation

#### Recommendations:

```sql
-- Add audit columns
ALTER TABLE EMPLOYEE ADD COLUMN CREATED_TS TIMESTAMP DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE EMPLOYEE ADD COLUMN CREATED_BY VARCHAR(50) DEFAULT USER;
ALTER TABLE EMPLOYEE ADD COLUMN UPDATED_TS TIMESTAMP;
ALTER TABLE EMPLOYEE ADD COLUMN UPDATED_BY VARCHAR(50);

-- Add triggers for audit trail
CREATE TRIGGER EMPLOYEE_AUDIT_TRG
  BEFORE UPDATE ON EMPLOYEE
  FOR EACH ROW
  SET NEW.UPDATED_TS = CURRENT_TIMESTAMP,
      NEW.UPDATED_BY = USER;

-- Add views for reporting
CREATE VIEW V_EMPLOYEE_SUMMARY AS
  SELECT 
    E.EMPNO,
    E.FIRSTNME || ' ' || E.LASTNAME AS FULLNAME,
    E.JOB,
    D.DEPTNAME,
    E.SALARY + COALESCE(E.BONUS, 0) + COALESCE(E.COMM, 0) AS TOTAL_COMP
  FROM EMPLOYEE E
  LEFT JOIN DEPARTMENT D ON E.WORKDEPT = D.DEPTNO;
```

### 3. **Code Modernization**

#### Current Patterns → Modern Patterns

| Current | Modern Alternative |
|---------|-------------------|
| Fixed-format RPG | **Free-format RPG** ✓ (Already using) |
| Embedded SQL | **SQL Stored Procedures** for complex logic |
| NOMAIN modules | **Service Programs** with proper versioning |
| Manual ID generation | **IDENTITY columns** or **SEQUENCES** |
| String concatenation | **SQL CONCAT** or **XMLGROUP** functions |

#### Example: Auto-increment Employee ID

**Current** (Manual in newemp.pgm):
```rpgle
Dcl-Proc getNewEmpId;
  EXEC SQL
    select max(int(empno))
    into :highestEmpId
    from employee;
  // Manual increment logic
End-Proc;
```

**Modern** (Database-driven):
```sql
-- Create sequence
CREATE SEQUENCE EMPNO_SEQ
  START WITH 100000
  INCREMENT BY 100
  NO CYCLE;

-- Modify table
ALTER TABLE EMPLOYEE 
  ALTER COLUMN EMPNO 
  SET DEFAULT NEXT VALUE FOR EMPNO_SEQ;
```

### 4. **Testing Modernization**

#### Current State:
- Basic test file exists (empdett.test.sqlrpgle)
- Limited test coverage

#### Recommendations:

```mermaid
graph TB
    subgraph "Testing Strategy"
        UNIT[Unit Tests<br/>RPGUnit/ILEUnit]
        INT[Integration Tests<br/>SQL Test Scripts]
        E2E[End-to-End Tests<br/>Selenium/Playwright]
        PERF[Performance Tests<br/>Load Testing]
    end
    
    subgraph "CI/CD Pipeline"
        GIT[Git Push]
        BUILD[Automated Build]
        TEST[Run Tests]
        DEPLOY[Deploy to Test]
        PROD[Deploy to Production]
    end
    
    GIT --> BUILD
    BUILD --> TEST
    TEST --> UNIT
    TEST --> INT
    TEST --> E2E
    TEST --> PERF
    TEST --> DEPLOY
    DEPLOY --> PROD
```

**Tools**:
- **RPGUnit**: Unit testing framework for RPG
- **ILEUnit**: Modern unit testing for ILE
- **Jenkins/GitLab CI**: Automated build and test
- **SonarQube**: Code quality analysis

### 5. **Security Enhancements**

#### Current Gaps:
- No authentication/authorization layer
- Direct database access from programs
- No input sanitization for SQL injection

#### Recommendations:

```mermaid
graph TB
    subgraph "Security Layers"
        AUTH[Authentication<br/>LDAP/OAuth2]
        AUTHZ[Authorization<br/>Role-Based Access]
        VALID[Input Validation<br/>Parameter Markers]
        AUDIT[Audit Logging<br/>All Changes]
        ENCRYPT[Encryption<br/>Sensitive Data]
    end
    
    USER[User] --> AUTH
    AUTH --> AUTHZ
    AUTHZ --> VALID
    VALID --> APP[Application]
    APP --> AUDIT
    APP --> ENCRYPT
    ENCRYPT --> DB[(Database)]
```

**Implementation**:
1. **Use parameter markers** in SQL (already doing this ✓)
2. **Implement role-based security** using IBM i object authorities
3. **Add audit logging** for all CRUD operations
4. **Encrypt sensitive data** (salary, personal info)
5. **Implement session management** for web interfaces

### 6. **Performance Optimization**

#### Recommendations:

```sql
-- Add indexes for common queries
CREATE INDEX IDX_EMP_WORKDEPT ON EMPLOYEE(WORKDEPT);
CREATE INDEX IDX_EMP_NAME ON EMPLOYEE(LASTNAME, FIRSTNME);
CREATE INDEX IDX_DEPT_NAME ON DEPARTMENT(DEPTNAME);

-- Use SQL instead of cursor loops where possible
-- Current: Cursor loop in LoadSubfile
-- Better: Single SELECT into array or temp table

-- Enable query optimization
CALL QSYS2.QCMDEXC('CHGQRYA QRYOPTLIB(CMPSYS)');
```

### 7. **Documentation & Maintenance**

#### Current State:
- Basic README
- No inline documentation
- No API documentation

#### Recommendations:

1. **Code Documentation**:
   - Add procedure headers with purpose, parameters, returns
   - Document complex business logic
   - Use meaningful variable names (already good ✓)

2. **API Documentation**:
   - OpenAPI/Swagger for REST APIs
   - Generate from code annotations

3. **Architecture Documentation**:
   - Keep this architecture.md updated
   - Document design decisions
   - Maintain data dictionary

4. **Runbooks**:
   - Deployment procedures
   - Troubleshooting guides
   - Disaster recovery plans

### 8. **Microservices Architecture (Long-term)**

```mermaid
graph TB
    subgraph "API Gateway"
        GATEWAY[Kong/Apigee]
    end
    
    subgraph "Microservices"
        DEPT_SVC[Department Service<br/>Node.js/Java]
        EMP_SVC[Employee Service<br/>Node.js/Java]
        AUTH_SVC[Auth Service<br/>OAuth2]
        REPORT_SVC[Reporting Service<br/>Python/R]
    end
    
    subgraph "Data Layer"
        DEPT_DB[(Department DB)]
        EMP_DB[(Employee DB)]
        CACHE[(Redis Cache)]
    end
    
    CLIENT[Web/Mobile Client] --> GATEWAY
    GATEWAY --> AUTH_SVC
    GATEWAY --> DEPT_SVC
    GATEWAY --> EMP_SVC
    GATEWAY --> REPORT_SVC
    
    DEPT_SVC --> DEPT_DB
    EMP_SVC --> EMP_DB
    DEPT_SVC --> CACHE
    EMP_SVC --> CACHE
    
    style GATEWAY fill:#ffe1e1
    style AUTH_SVC fill:#e1f5ff
```

**Benefits**:
- Independent scaling
- Technology flexibility
- Fault isolation
- Easier deployment

**Challenges**:
- Increased complexity
- Distributed transactions
- Network latency
- Monitoring overhead

## Migration Roadmap

### Phase 1: Foundation (3-6 months)
- [ ] Implement comprehensive unit tests
- [ ] Add audit columns and triggers
- [ ] Create REST API layer
- [ ] Set up CI/CD pipeline
- [ ] Document all procedures

### Phase 2: Modernize UI (6-9 months)
- [ ] Develop web frontend (React/Angular)
- [ ] Implement authentication/authorization
- [ ] Create mobile-responsive design
- [ ] Migrate department management
- [ ] Migrate employee management

### Phase 3: Enhance Backend (9-12 months)
- [ ] Refactor to service programs
- [ ] Implement caching layer
- [ ] Add performance monitoring
- [ ] Optimize database queries
- [ ] Implement message queuing

### Phase 4: Advanced Features (12+ months)
- [ ] Analytics and reporting dashboard
- [ ] Machine learning integration
- [ ] Real-time notifications
- [ ] Advanced search capabilities
- [ ] Integration with external systems

## Conclusion

The Company System demonstrates solid IBM i development practices with modern SQLRPGLE and proper separation of concerns. The suggested modernizations focus on:

1. **Preserving existing business logic** while adding modern interfaces
2. **Incremental migration** to minimize risk
3. **Leveraging IBM i strengths** (DB2, security, reliability)
4. **Adding modern capabilities** (web UI, APIs, testing)

The architecture is well-suited for gradual modernization, allowing the organization to maintain existing functionality while progressively adopting modern technologies and practices.