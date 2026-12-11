-- Виконати один раз у порожній навчальній базі.
BEGIN;
CREATE SCHEMA IF NOT EXISTS training;
SET LOCAL search_path TO training, public;

CREATE TABLE departments (
    department_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE document_types (
    type_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE documents (
    document_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reg_no text NOT NULL UNIQUE,
    title text NOT NULL,
    created_on date NOT NULL,
    department_id integer NOT NULL
        REFERENCES departments(department_id) ON DELETE RESTRICT,
    type_id integer NOT NULL
        REFERENCES document_types(type_id) ON DELETE RESTRICT,
    status text NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'review', 'approved'))
);

CREATE TABLE tags (
    tag_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE document_tags (
    document_id integer REFERENCES documents(document_id)
        ON DELETE CASCADE,
    tag_id integer REFERENCES tags(tag_id)
        ON DELETE RESTRICT,
    PRIMARY KEY (document_id, tag_id)
);

CREATE INDEX idx_documents_department ON documents(department_id);
CREATE INDEX idx_documents_type ON documents(type_id);
CREATE INDEX idx_document_tags_tag ON document_tags(tag_id);
COMMIT;
