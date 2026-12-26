# Printing a template for a person, from their page (Fernando, 2026-12-26):
# whoever can create people. The latest prints, with who and when, only
# for admins, as with a loan's (PrivateDocumentPrintPolicy).
class PersonDocumentPrintPolicy < PrivateDocumentPrintPolicy
  self.module_key = "administration"
  self.submodule_key = "people"
end
