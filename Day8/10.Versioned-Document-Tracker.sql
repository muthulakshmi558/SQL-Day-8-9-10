-- 1. Base Tables

CREATE TABLE documents (
    doc_id INT PRIMARY KEY,
    doc_name VARCHAR(100)
);

CREATE TABLE document_versions (
    version_id INT PRIMARY KEY,
    doc_id INT,
    version_number INT,
    content TEXT,
    updated_at DATETIME,
    FOREIGN KEY (doc_id) REFERENCES documents(doc_id)
);

CREATE TABLE document_dependencies (
    doc_id INT,
    depends_on_doc_id INT,
    FOREIGN KEY (doc_id) REFERENCES documents(doc_id),
    FOREIGN KEY (depends_on_doc_id) REFERENCES documents(doc_id)
);

-- 2. Sample Data

-- Documents
INSERT INTO documents VALUES
(1, 'Employee Handbook'),
(2, 'HR Policy'),
(3, 'Code of Conduct'),
(4, 'Manager Guidelines');

-- Versions
INSERT INTO document_versions VALUES
(101, 1, 1, 'Initial draft of handbook', '2024-01-01'),
(102, 1, 2, 'Added leave policy', '2024-02-01'),
(103, 1, 3, 'Updated holidays section', '2024-03-01'),
(104, 2, 1, 'HR policy v1', '2024-01-10'),
(105, 2, 2, 'Updated benefits', '2024-03-10'),
(106, 3, 1, 'Initial draft', '2024-02-05'),
(107, 4, 1, 'Manager guide v1', '2024-01-15');

-- Dependencies
INSERT INTO document_dependencies VALUES
(4, 1),  -- Manager Guidelines depends on Employee Handbook
(4, 2),  -- Manager Guidelines depends on HR Policy
(2, 3);  -- HR Policy depends on Code of Conduct

-- 3. CTEs and Analysis

-- A. Version Order per Document
WITH VersionOrder AS (
    SELECT
        v.doc_id,
        d.doc_name,
        v.version_number,
        v.content,
        v.updated_at,
        ROW_NUMBER() OVER (PARTITION BY v.doc_id ORDER BY v.version_number) AS version_order,
        LAG(v.content) OVER (PARTITION BY v.doc_id ORDER BY v.version_number) AS previous_content
    FROM document_versions v
    JOIN documents d ON v.doc_id = d.doc_id
)

-- B. Recursive CTE: Document Dependency Chain
, DependencyChain AS (
    SELECT
        d.doc_id,
        d.doc_name,
        dd.depends_on_doc_id,
        CAST(d.doc_name AS VARCHAR(500)) AS path
    FROM document_dependencies dd
    JOIN documents d ON d.doc_id = dd.doc_id

    UNION ALL

    SELECT
        dc.doc_id,
        d2.doc_name,
        dd.depends_on_doc_id,
        CONCAT(dc.path, ' → ', d2.doc_name)
    FROM document_dependencies dd
    JOIN documents d2 ON dd.depends_on_doc_id = d2.doc_id
    JOIN DependencyChain dc ON dc.depends_on_doc_id = dd.doc_id
)

-- C. Latest Version Per Document
, LatestVersions AS (
    SELECT
        doc_id,
        MAX(version_number) AS latest_version
    FROM document_versions
    GROUP BY doc_id
)

-- D. Filtered Version Statuses
, VersionStatus AS (
    SELECT
        vo.doc_id,
        vo.doc_name,
        vo.version_number,
        vo.content,
        vo.updated_at,
        lv.latest_version,
        CASE 
            WHEN vo.version_number = lv.latest_version THEN 'Current'
            ELSE 'Outdated'
        END AS version_status
    FROM VersionOrder vo
    JOIN LatestVersions lv ON vo.doc_id = lv.doc_id
)

-- 4. Final SELECTs

-- A. Version History with Change Tracking
SELECT * FROM VersionOrder ORDER BY doc_id, version_order;

-- B. Document Dependency Chain
SELECT DISTINCT doc_id, path FROM DependencyChain ORDER BY path;

-- C. Current & Outdated Versions
SELECT * FROM VersionStatus ORDER BY doc_id, version_number;

-- D. Broken Versions: Documents with no versions at all
SELECT d.doc_id, d.doc_name
FROM documents d
LEFT JOIN document_versions v ON d.doc_id = v.doc_id
WHERE v.doc_id IS NULL;
