# app/utils/doc_parser.py
import fitz  # PyMuPDF
import docx

def extract_text_from_pdf(file_path: str) -> str:
    text_chunks = []
    with fitz.open(file_path) as doc:
        for page in doc:
            page_text = page.get_text("text")
            if page_text:
                text_chunks.append(page_text)

    return "\n".join(text_chunks).strip()

def extract_text_from_docx(file_path: str) -> str:
    try:
        doc = docx.Document(file_path)
    except Exception as exc:
        raise ValueError(f"Unable to parse DOCX file: {exc}")

    return "\n".join([para.text for para in doc.paragraphs]).strip()
